import 'dart:convert';

import 'package:el_csadmin/data/local/app_preferences_store.dart';
import 'package:el_csadmin/features/updater/domain/repositories/update_preferences.dart';

class UpdatePreferencesImpl implements UpdatePreferences {
  final AppPreferencesStore _preferences;

  const UpdatePreferencesImpl(this._preferences);

  @override
  Future<String?> skippedVersion() async => _preferences.updaterSkippedVersion;

  @override
  Future<void> saveSkippedVersion(String? version) =>
      _preferences.setUpdaterSkippedVersion(version);

  @override
  Future<UpdateReminder?> reminder() async {
    final value = _preferences.updaterReminderRaw;
    if (value.isEmpty) return null;
    try {
      final map = jsonDecode(value);
      if (map is! Map) return null;
      final version = map['version'];
      final at = DateTime.tryParse('${map['at']}');
      if (version is! String || at == null) return null;
      return UpdateReminder(version, at);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> saveReminder(UpdateReminder? reminder) async {
    if (reminder == null) {
      await _preferences.setUpdaterReminderRaw(null);
      return;
    }
    await _preferences.setUpdaterReminderRaw(
      jsonEncode({
        'version': reminder.version,
        'at': reminder.at.toUtc().toIso8601String(),
      }),
    );
  }
}
