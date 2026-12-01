import 'package:el_csadmin/features/updater/domain/entities/app_version.dart';
import 'package:el_csadmin/features/updater/domain/entities/appcast_release.dart';

enum UpdateStatus {
  unsupported,
  idle,
  checking,
  upToDate,
  available,
  downloading,
  ready,
  installing,
  failed,
}

/// One-off events for snack bars and dialogs (separate from the state).
enum UpdateNotice {
  upToDate,
  checkFailed,
  showDetails,
  installFailed,
  downloadFailed,
  verifyFailed,
}

/// Outcome of one appcast check.
enum UpdateCheckResult {
  /// appcast.xml was read.
  done,

  /// Auto update is off in this build.
  disabled,

  /// The server could not be reached or had no usable appcast.xml.
  failed,
}

const Object _unset = Object();

class UpdateState {
  final UpdateStatus status;
  final AppVersion current;

  /// Newest release above [current]; null when up to date.
  final AppcastRelease? release;

  /// Every release for this platform, newest first.
  final List<AppcastRelease> history;
  final bool critical;
  final bool forced;
  final bool skipped;
  final bool prompt;
  final bool detailsOpen;
  final int received;
  final int total;
  final DateTime? checkedAt;

  const UpdateState({
    required this.status,
    required this.current,
    this.release,
    this.history = const [],
    this.critical = false,
    this.forced = false,
    this.skipped = false,
    this.prompt = false,
    this.detailsOpen = false,
    this.received = 0,
    this.total = 0,
    this.checkedAt,
  });

  bool get isSupported => status != UpdateStatus.unsupported;
  bool get hasUpdate => release != null;

  /// Header icon.
  bool get showIndicator => isSupported && hasUpdate && !skipped;

  /// Bottom-right prompt card.
  bool get showPrompt => prompt && hasUpdate && !detailsOpen && !forced;

  /// The "Update required" screen covers the app.
  bool get blocksApp => forced && hasUpdate;

  /// 0..1 while downloading, null when the size is unknown.
  double? get progress {
    if (total <= 0) return null;
    return (received / total).clamp(0.0, 1.0);
  }

  UpdateState copyWith({
    UpdateStatus? status,
    AppVersion? current,
    Object? release = _unset,
    List<AppcastRelease>? history,
    bool? critical,
    bool? forced,
    bool? skipped,
    bool? prompt,
    bool? detailsOpen,
    int? received,
    int? total,
    Object? checkedAt = _unset,
  }) {
    return UpdateState(
      status: status ?? this.status,
      current: current ?? this.current,
      release: identical(release, _unset)
          ? this.release
          : release as AppcastRelease?,
      history: history ?? this.history,
      critical: critical ?? this.critical,
      forced: forced ?? this.forced,
      skipped: skipped ?? this.skipped,
      prompt: prompt ?? this.prompt,
      detailsOpen: detailsOpen ?? this.detailsOpen,
      received: received ?? this.received,
      total: total ?? this.total,
      checkedAt: identical(checkedAt, _unset)
          ? this.checkedAt
          : checkedAt as DateTime?,
    );
  }
}
