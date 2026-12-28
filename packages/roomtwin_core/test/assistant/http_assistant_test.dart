import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/assistant/assistant.dart';
import 'package:roomtwin_core/src/assistant/http_assistant.dart';
import 'package:roomtwin_core/src/engine/layout_engine.dart';
import 'package:roomtwin_core/src/model/design.dart';

import '../support/engine.dart';
import '../support/layouts.dart';
import '../support/rooms.dart';

/// Talks to a real server on this computer.
void main() {
  setUpAll(initEngineForTest);

  late HttpServer server;
  late FutureOr<void> Function(HttpRequest request, String body) answer;
  final paths = <String>[];

  setUp(() async {
    paths.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      paths.add('${request.method} ${request.uri.path}');
      final body = await utf8.decodeStream(request);
      await answer(request, body);
      await request.response.close();
    });
  });
  tearDown(() => server.close(force: true));

  HttpAssistant assistant({Duration patience = const Duration(seconds: 5)}) =>
      HttpAssistant(
        AssistantAccess(
          address: serverAddress('http://localhost:${server.port}/ai')!,
          code: 'the-code',
        ),
        patience: patience,
      );
  Future<UnderstoodWish> understand() => assistant().understand(
    'أريد غرفة هادئة',
    design: Design(room: rectangularRoom(), items: messyItems),
    spots: [for (final _ in messyItems) EngineSpot.wall],
    language: 'ar',
  );
  Matcher failsWith(AssistantProblem problem) => throwsA(
    isA<AssistantException>().having((e) => e.problem, 'problem', problem),
  );

  test('a wish goes there and comes back', () async {
    answer = (request, body) {
      final headers = request.headers;
      expect(headers.value('authorization'), 'Bearer the-code');
      expect(headers.contentType!.mimeType, 'application/json');
      expect((jsonDecode(body) as Map)['wish'], 'أريد غرفة هادئة');
      request.response.add(
        utf8.encode(
          jsonEncode({
            'weights': {
              for (final name in [
                'ergonomics',
                'movement',
                'light',
                'airflow',
                'appearance',
              ])
                name: 1,
            },
            'wishes': [
              {'kind': 'stay', 'item': 0},
            ],
            'notPossible': 'لا طلاء',
          }),
        ),
      );
    };
    final understood = await understand();
    expect(understood.wishes.list.single.kind, EngineWishKind.stay);
    expect(understood.notPossible, 'لا طلاء');
    expect(paths, ['POST /ai/v1/wishes']);
  });

  test('each trouble has its name', () async {
    for (final (status, body, problem) in [
      (401, '{"error":"wrong_code"}', AssistantProblem.wrongCode),
      (422, '{"error":"refused"}', AssistantProblem.refused),
      (429, '{"error":"too_many"}', AssistantProblem.tooMany),
      (502, '{"error":"unusable_answer"}', AssistantProblem.unusable),
      (503, '{"error":"busy"}', AssistantProblem.busy),
      (503, '{"error":"not_set_up"}', AssistantProblem.notSetUp),
      (400, '{"error":"bad_request"}', AssistantProblem.unusable),
      (404, '<html>', AssistantProblem.offline),
      (200, '<html>', AssistantProblem.unusable),
      (200, '{}', AssistantProblem.unusable),
      (200, '"${'a' * 70000}"', AssistantProblem.unusable),
    ]) {
      answer = (request, _) => request.response
        ..statusCode = status
        ..write(body);
      await expectLater(understand(), failsWith(problem), reason: '$status');
    }
  });

  test('the code is not carried to another server', () async {
    answer = (request, _) => request.response
      ..statusCode = 307
      ..headers.set('location', 'http://localhost:${server.port}/elsewhere');
    await expectLater(understand(), failsWith(AssistantProblem.offline));
    expect(paths, hasLength(1));
  });

  test('checking sends nothing about the room', () async {
    answer = (request, body) {
      expect(body, '{}');
      request.response.write('{"ok":true}');
    };
    await assistant().check();
    expect(paths, ['POST /ai/v1/check']);
  });

  test('nobody waits for ever', () async {
    final never = Completer<void>();
    answer = (_, _) => never.future;
    await expectLater(
      assistant(patience: const Duration(milliseconds: 100)).check(),
      failsWith(AssistantProblem.busy),
    );
    never.complete();
  });

  test('without a server it says so', () async {
    final gone = assistant();
    await server.close(force: true);
    await expectLater(gone.check(), failsWith(AssistantProblem.offline));
  });
}
