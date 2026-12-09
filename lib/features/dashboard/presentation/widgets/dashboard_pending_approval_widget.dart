import 'dart:async';
import 'package:el_csadmin/core/notifications/dashboard_notification_center.dart';
import 'package:el_csadmin/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:el_csadmin/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:el_csadmin/features/online/approval/domain/entities/approval_request.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_bloc.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_event.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_state.dart';
import 'package:el_csadmin/features/online/approval/presentation/pages/approval_screen_page.dart';
import 'package:el_csadmin/features/online/approval/presentation/widgets/approval_detail_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/src/app_colors.dart';
import 'dashboard_palette.dart';

class DashboardPendingApprovalWidget extends StatefulWidget {
  const DashboardPendingApprovalWidget({super.key});

  @override
  State<DashboardPendingApprovalWidget> createState() =>
      _DashboardPendingApprovalWidgetState();
}

class _DashboardPendingApprovalWidgetState
    extends State<DashboardPendingApprovalWidget> {
  Timer? _refreshTimer;
  Timer? _notificationTimer;
  OverlayEntry? _notificationOverlay;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      context.read<ApprovalScreenBloc>().add(
        const FetchApprovals(silent: true),
      );
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _notificationTimer?.cancel();
    _notificationOverlay?.remove();
    super.dispose();
  }

  void _showActionNotification({
    required String message,
    required bool success,
  }) {
    DashboardNotificationCenter.instance.add(
      message: message,
      success: success,
    );
    _notificationTimer?.cancel();
    _notificationOverlay?.remove();

    final overlay = Overlay.of(context);
    _notificationOverlay = OverlayEntry(
      builder: (overlayContext) => Positioned(
        top: 76,
        right: 32,
        child: Material(
          color: Colors.transparent,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: success
                  ? const Color(0xFF123C37)
                  : const Color(0xFF4A2028),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: success
                    ? const Color(0xFF2EBDAD)
                    : const Color(0xFFFF647C),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.24),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  success ? Icons.check_circle_outline : Icons.error_outline,
                  size: 18,
                  color: success
                      ? const Color(0xFF5DE0D0)
                      : const Color(0xFFFF8A9B),
                ),
                const SizedBox(width: 9),
                Flexible(
                  child: Text(
                    message,
                    maxLines: 4,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: _hideActionNotification,
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(2),
                    child: Icon(Icons.close, color: Colors.white70, size: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    overlay.insert(_notificationOverlay!);
    _notificationTimer = Timer(const Duration(seconds: 4), () {
      _hideActionNotification();
    });
  }

  void _hideActionNotification() {
    _notificationTimer?.cancel();
    _notificationTimer = null;
    _notificationOverlay?.remove();
    _notificationOverlay = null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = DashboardPalette.of(context);
    return Container(
      width: double.infinity,
      decoration: palette.panel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardPanelHeader(
            title: "Pending Approval",
            trailing: TextButton(
              onPressed: () {
                final approvalBloc = context.read<ApprovalScreenBloc>();
                final dashboardBloc = context.read<DashboardBloc>();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const ApprovalScreenPage(showBackButton: true),
                  ),
                ).then((_) {
                  approvalBloc.add(const FetchApprovals(silent: true));
                  dashboardBloc.add(FetchDashboardMetricsEvent());
                });
              },
              child: Text(
                "View All",
                style: TextStyle(
                  color: palette.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(
            child: BlocConsumer<ApprovalScreenBloc, ApprovalScreenState>(
              listenWhen: (previous, current) =>
                  previous.isActionInProgress && !current.isActionInProgress,
              listener: (context, state) {
                final action = state.action == ApprovalAction.approve
                    ? 'approved'
                    : 'rejected';
                final saved =
                    state.actionStatus == ApprovalActionStatus.success;
                _showActionNotification(
                  message: !saved
                      ? 'The approval could not be $action. ${state.actionMessage}'
                      : state.refreshFailed
                      ? '${state.actionTarget} was successfully $action, but the approval list could not be refreshed.'
                      : '${state.actionTarget} was successfully $action.',
                  success: saved,
                );
                if (saved) {
                  context.read<DashboardBloc>().add(
                    FetchDashboardMetricsEvent(),
                  );
                }
              },
              buildWhen: (previous, current) =>
                  previous.status != current.status ||
                  previous.items != current.items ||
                  previous.errorMessage != current.errorMessage,
              builder: (context, state) {
                if (state.isLoading) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: palette.accent,
                      strokeWidth: 2.5,
                    ),
                  );
                }
                if (state.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        "Failed to load data:\n${state.errorMessage}",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: palette.error),
                      ),
                    ),
                  );
                }
                if (state.status == ApprovalStatus.initial) {
                  return const SizedBox();
                }

                final pendingList = state.items
                    .where((item) => item.isPending)
                    .toList();

                if (pendingList.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: palette.success.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.check_rounded,
                              color: palette.success,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            "No customers are awaiting approval",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: palette.subText,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: pendingList.length,
                  separatorBuilder: (context, index) =>
                      Divider(color: palette.border, height: 1),
                  itemBuilder: (context, index) {
                    final ApprovalRequest item = pendingList[index];

                    return Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: palette.avatar,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              item.loginId.isNotEmpty
                                  ? item.loginId[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                color: palette.text,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.loginId,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.text,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.subText,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              "${item.actionLabel} ${item.loginTypeLabel}",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.subText,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.statusPending.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: palette.pending,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "Pending",
                                  style: TextStyle(
                                    color: palette.pending,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: () =>
                                showApprovalDetailDialog(context, item),
                            icon: Icon(
                              Icons.chevron_right_rounded,
                              color: palette.subText,
                              size: 22,
                            ),
                            splashRadius: 20,
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
