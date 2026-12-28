import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../engine/layout_engine.dart';
import '../model/design.dart';
import 'assistant.dart';
import 'messages.dart';

/// Talks to the small server in `server/`.
class HttpAssistant implements Assistant {
  HttpAssistant(this.access, {this.patience = const Duration(seconds: 50)});

  final AssistantAccess access;

  /// A little longer than the server waits for the AI.
  final Duration patience;

  static const _longestAnswer = 64 * 1024;

  @override
  Future<void> check() async {
    await _post('check', const {});
  }

  @override
  Future<UnderstoodWish> understand(
    String wish, {
    required Design design,
    required List<EngineSpot> spots,
    required String language,
  }) => _read(
    'wishes',
    wishMessage(wish, design: design, spots: spots, language: language),
    (json) => readUnderstood(json, items: design.items.length),
  );

  @override
  Future<String> explain({
    required List<String> better,
    required List<String> worse,
    required String language,
  }) => _read(
    'explain',
    explainMessage(better: better, worse: worse, language: language),
    (json) => readExplanation(json, notes: [...better, ...worse]),
  );

  Future<T> _read<T>(
    String path,
    Map<String, Object> message,
    T Function(Object? json) read,
  ) async {
    final text = await _post(path, message);
    try {
      return read(jsonDecode(text));
    } on FormatException catch (error) {
      throw AssistantException(AssistantProblem.unusable, error.message);
    }
  }

  Future<String> _post(String path, Map<String, Object> message) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      return await _send(client, path, message).timeout(patience);
    } on TimeoutException {
      throw const AssistantException(AssistantProblem.busy, 'no answer');
    } on IOException catch (error) {
      // No connection, a wrong certificate, or not a web server.
      throw AssistantException(
        AssistantProblem.offline,
        '${error.runtimeType}',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _send(
    HttpClient client,
    String path,
    Map<String, Object> message,
  ) async {
    final address = access.address;
    final request = await client.postUrl(
      address.replace(path: '${address.path}/v1/$path'),
    );
    request
      // The code is for this server only.
      ..followRedirects = false
      ..headers.contentType = ContentType.json
      ..headers.set(HttpHeaders.authorizationHeader, 'Bearer ${access.code}')
      ..add(utf8.encode(jsonEncode(message)));
    final response = await request.close();
    final bytes = <int>[];
    await for (final part in response) {
      bytes.addAll(part);
      if (bytes.length > _longestAnswer) {
        throw const AssistantException(AssistantProblem.unusable, 'too long');
      }
    }
    final text = utf8.decode(bytes, allowMalformed: true);
    if (response.statusCode == HttpStatus.ok) return text;
    throw AssistantException(switch (response.statusCode) {
      401 => AssistantProblem.wrongCode,
      422 => AssistantProblem.refused,
      429 => AssistantProblem.tooMany,
      503 when text.contains('"not_set_up"') => AssistantProblem.notSetUp,
      503 => AssistantProblem.busy,
      // Something else lives at this address.
      404 || >= 300 && < 400 => AssistantProblem.offline,
      _ => AssistantProblem.unusable,
    }, 'status ${response.statusCode}');
  }
}
