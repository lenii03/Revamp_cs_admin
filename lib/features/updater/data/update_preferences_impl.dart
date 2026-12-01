import 'dart:convert';

import 'package:el_csadmin/data/local/session_service.dart';
import 'package:el_csadmin/features/updater/domain/repositories/update_preferences.dart';

class UpdatePreferencesImpl implements UpdatePreferences {
  final SessionService _session;

  const UpdatePreferencesImpl(this._session);

  @override
  Future<String?> skippedVersion() async {
    final value = _session.read(SessionKey.updaterSkippedVersion);
    return value.isEmpty ? null : value;
  }

  @override
  Future<void> saveSkippedVersion(String? version) async {
    if (version == null || version.isEmpty) {
      await _session.remove(SessionKey.updaterSkippedVersion);
    } else {
      await _session.write(SessionKey.updaterSkippedVersion, version);
    }
  }

  @override
  Future<UpdateReminder?> reminder() async {
    final value = _session.read(SessionKey.updaterReminder);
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
      await _session.remove(SessionKey.updaterReminder);
      return;
    }
    await _session.write(
      SessionKey.updaterReminder,
      jsonEncode({
        'version': reminder.version,
        'at': reminder.at.toUtc().toIso8601String(),
      }),
    );
  }
}
