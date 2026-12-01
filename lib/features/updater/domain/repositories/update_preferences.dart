class UpdateReminder {
  final String version;
  final DateTime at;

  const UpdateReminder(this.version, this.at);
}

abstract interface class UpdatePreferences {
  /// Version (`1.2.3+4`) the user chose to skip.
  Future<String?> skippedVersion();
  Future<void> saveSkippedVersion(String? version);

  /// Last "remind me later" (version + time).
  Future<UpdateReminder?> reminder();
  Future<void> saveReminder(UpdateReminder? reminder);
}
