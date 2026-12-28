import 'package:flutter/foundation.dart';

import '../assistant/assistant.dart';
import '../units/display_measure.dart';
import 'app_database.dart';

enum ThemeChoice { system, light, dark }

/// What the user picked in Settings.
@immutable
class Preferences {
  const Preferences({
    this.languageCode,
    this.theme = ThemeChoice.system,
    this.unit = LengthUnit.centimetres,
    this.agreedToAssistant = false,
    this.assistantAccess,
  });

  /// Null follows the phone.
  final String? languageCode;
  final ThemeChoice theme;
  final LengthUnit unit;

  /// The user read what is sent, and agreed. Off until then, and off again as
  /// soon as they turn it off.
  final bool agreedToAssistant;

  /// Kept while the assistant is off, so that it is not typed twice.
  final AssistantAccess? assistantAccess;

  Preferences copyWith({
    String? Function()? languageCode,
    ThemeChoice? theme,
    LengthUnit? unit,
    bool? agreedToAssistant,
    AssistantAccess? assistantAccess,
  }) => Preferences(
    languageCode: languageCode == null ? this.languageCode : languageCode(),
    theme: theme ?? this.theme,
    unit: unit ?? this.unit,
    agreedToAssistant: agreedToAssistant ?? this.agreedToAssistant,
    assistantAccess: assistantAccess ?? this.assistantAccess,
  );

  @override
  bool operator ==(Object other) =>
      other is Preferences &&
      other.languageCode == languageCode &&
      other.theme == theme &&
      other.unit == unit &&
      other.agreedToAssistant == agreedToAssistant &&
      other.assistantAccess == assistantAccess;

  @override
  int get hashCode => Object.hash(
    languageCode,
    theme,
    unit,
    agreedToAssistant,
    assistantAccess,
  );
}

class PreferencesRepository {
  PreferencesRepository(this._db);

  final AppDatabase _db;

  static const _language = 'language';
  static const _theme = 'theme';
  static const _unit = 'unit';
  static const _agreed = 'assistantAgreed';
  static const _address = 'assistantAddress';
  static const _code = 'assistantCode';

  /// Raise this when more is sent than people agreed to. Then the app asks again.
  static const _agreement = '1';

  Stream<Preferences> watch() => _db.select(_db.preferenceEntries).watch().map((
    rows,
  ) {
    final values = {for (final row in rows) row.name: row.value};
    return Preferences(
      languageCode: values[_language],
      theme:
          ThemeChoice.values.asNameMap()[values[_theme]] ?? ThemeChoice.system,
      unit:
          LengthUnit.values.asNameMap()[values[_unit]] ??
          LengthUnit.centimetres,
      agreedToAssistant: values[_agreed] == _agreement,
      assistantAccess: switch ((
        serverAddress(values[_address] ?? ''),
        values[_code],
      )) {
        (final address?, final code?) => AssistantAccess(
          address: address,
          code: code,
        ),
        _ => null,
      },
    );
  });

  Future<void> save(Preferences preferences) => _db.transaction(() async {
    final language = preferences.languageCode;
    if (language == null) {
      await (_db.delete(
        _db.preferenceEntries,
      )..where((p) => p.name.equals(_language))).go();
    } else {
      await _put(_language, language);
    }
    await _put(_theme, preferences.theme.name);
    await _put(_unit, preferences.unit.name);
    await _put(_agreed, preferences.agreedToAssistant ? _agreement : '');
    if (preferences.assistantAccess case final access?) {
      await _put(_address, '${access.address}');
      await _put(_code, access.code);
    }
  });

  Future<void> _put(String name, String value) => _db
      .into(_db.preferenceEntries)
      .insertOnConflictUpdate(
        PreferenceEntriesCompanion.insert(name: name, value: value),
      );
}
