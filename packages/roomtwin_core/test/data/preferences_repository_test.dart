import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roomtwin_core/src/assistant/assistant.dart';
import 'package:roomtwin_core/src/data/app_database.dart';
import 'package:roomtwin_core/src/data/preferences_repository.dart';
import 'package:roomtwin_core/src/units/display_measure.dart';

void main() {
  late AppDatabase db;
  late PreferencesRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = PreferencesRepository(db);
  });
  tearDown(() => db.close());

  test('a new install follows the phone and uses centimetres', () async {
    final prefs = await repository.watch().first;
    expect(prefs, const Preferences());
    expect(prefs.languageCode, isNull);
    expect(prefs.theme, ThemeChoice.system);
    expect(prefs.unit, LengthUnit.centimetres);
  });

  test(
    'choices are remembered, and can go back to the phone default',
    () async {
      const chosen = Preferences(
        languageCode: 'ar',
        theme: ThemeChoice.dark,
        unit: LengthUnit.inches,
      );
      await repository.save(chosen);
      expect(await repository.watch().first, chosen);

      await repository.save(const Preferences());
      expect(await repository.watch().first, const Preferences());
    },
  );

  test('a value from a newer version falls back instead of crashing', () async {
    await db
        .into(db.preferenceEntries)
        .insert(
          PreferenceEntriesCompanion.insert(name: 'theme', value: 'sepia'),
        );
    expect((await repository.watch().first).theme, ThemeChoice.system);
  });

  test(
    'the assistant is off until the user agrees, and off again after',
    () async {
      expect((await repository.watch().first).agreedToAssistant, isFalse);
      final on = const Preferences().copyWith(
        agreedToAssistant: true,
        assistantAccess: AssistantAccess(
          address: Uri.parse('https://room.example/ai'),
          code: 'code',
        ),
      );
      await repository.save(on);
      expect(await repository.watch().first, on);

      // The address is kept, so that it is not typed twice.
      final off = on.copyWith(agreedToAssistant: false);
      await repository.save(off);
      expect(await repository.watch().first, off);
      expect(off.assistantAccess, on.assistantAccess);
    },
  );

  test('agreeing to something older does not count', () async {
    await db
        .into(db.preferenceEntries)
        .insert(
          PreferenceEntriesCompanion.insert(
            name: 'assistantAgreed',
            value: '0',
          ),
        );
    expect((await repository.watch().first).agreedToAssistant, isFalse);
  });
}
