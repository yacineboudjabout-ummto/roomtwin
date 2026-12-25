import 'package:flutter/foundation.dart';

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
  });

  /// Null follows the phone.
  final String? languageCode;
  final ThemeChoice theme;
  final LengthUnit unit;

  @override
  bool operator ==(Object other) =>
      other is Preferences &&
      other.languageCode == languageCode &&
      other.theme == theme &&
      other.unit == unit;

  @override
  int get hashCode => Object.hash(languageCode, theme, unit);
}

class PreferencesRepository {
  PreferencesRepository(this._db);

  final AppDatabase _db;

  static const _language = 'language';
  static const _theme = 'theme';
  static const _unit = 'unit';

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
  });

  Future<void> _put(String name, String value) => _db
      .into(_db.preferenceEntries)
      .insertOnConflictUpdate(
        PreferenceEntriesCompanion.insert(name: name, value: value),
      );
}
