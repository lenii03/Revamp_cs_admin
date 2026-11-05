import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/features/online/approval/domain/entities/approval_linked_account.dart';
import 'package:el_csadmin/features/online/approval/domain/entities/approval_request.dart';
import 'package:el_csadmin/injector.dart';
import 'package:el_csadmin/shared/widgets/app_data_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trina_grid/trina_grid.dart';

import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../core/utils/app_date_formatter.dart';
import '../bloc/approval_bloc.dart';
import '../bloc/approval_event.dart';
import '../bloc/approval_linked_accounts_cubit.dart';
import '../bloc/approval_linked_accounts_state.dart';
import '../bloc/approval_state.dart';

Future<void> showApprovalDetailDialog(
  BuildContext context,
  ApprovalRequest request,
) {
  final bloc = context.read<ApprovalScreenBloc>();
  return showDialog<void>(
    context: context,
    routeSettings: const RouteSettings(name: LogId.mdiApproval),
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: bloc),
        BlocProvider(
          create: (_) => locator<ApprovalLinkedAccountsCubit>()
            ..loadLinked(request.loginId)
            ..loadNewLinked(request.approvalId),
        ),
      ],
      child: ApprovalDetailDialog(request: request),
    ),
  );
}

/// Stays open while the decision is sent and when it fails, unless the server
/// closed the request.
class ApprovalDetailDialog extends StatelessWidget {
  const ApprovalDetailDialog({super.key, required this.request});

  final ApprovalRequest request;

  /// A failed Approve can make the server reject the request, so the fresh list
  /// decides whether it can still be processed here.
  bool _isFinished(ApprovalScreenState state) {
    if (state.actionStatus == ApprovalActionStatus.success) return true;
    if (state.refreshFailed) return false;
    final fresh = state.items.where(
      (item) => item.approvalId == request.approvalId,
    );
    return fresh.isEmpty || !fresh.first.isPending;
  }

  void _close(BuildContext context) {
    // Removes this dialog even when the result popup is already on top of it.
    final route = ModalRoute.of(context);
    if (route != null) Navigator.of(context).removeRoute(route);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dialogBgColor = isDark
        ? AppColors.systemGroupedBackgroundDark
        : AppColors.white;
    final textColor = isDark ? Colors.white : AppColors.black;

    Widget text(String value) => Text(
      value.trim().isEmpty ? '-' : value,
      style: TextStyle(color: textColor, fontSize: 13),
    );

    return BlocConsumer<ApprovalScreenBloc, ApprovalScreenState>(
      listenWhen: (previous, current) =>
          previous.isActionInProgress && !current.isActionInProgress,
      listener: (context, state) {
        if (_isFinished(state)) _close(context);
      },
      buildWhen: (previous, current) =>
          previous.isActionInProgress != current.isActionInProgress,
      builder: (context, state) {
        final isBusy = state.isActionInProgress;
        return PopScope(
          canPop: !isBusy,
          child: Dialog(
            backgroundColor: dialogBgColor,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Container(
              width: 600,
              padding: const EdgeInsets.all(28.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Approval',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        InkWell(
                          onTap: isBusy ? null : () => Navigator.pop(context),
                          child: const Icon(
                            Icons.close,
                            color: AppColors.destructiveRedDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _InfoRow('Action', _actionText(isDark), textColor),
                    _InfoRow('Login Id', text(request.loginId), textColor),
                    _InfoRow(
                      'Login Type',
                      text(request.loginTypeLabel),
                      textColor,
                    ),
                    _InfoRow(
                      'Sales / Branch Id',
                      text(request.salesId),
                      textColor,
                    ),
                    _InfoRow('Email', text(request.email), textColor),
                    _InfoRow(
                      'Handphone No',
                      text(request.handphoneNo),
                      textColor,
                    ),
                    _InfoRow('Birth Date', text(request.birthDate), textColor),
                    _InfoRow('Status', _statusBadge(), textColor),
                    _InfoRow('Permissions', _permissions(textColor), textColor),
                    _InfoRow(
                      'Expired',
                      text(
                        request.isNeverExpired
                            ? 'Never Expired'
                            : AppDateFormatter.toDayMonthYear(
                                request.accountExpired,
                              ),
                      ),
                      textColor,
                    ),
                    const SizedBox(height: 16),
                    _LinkedAccountsSection(request: request),
                    const SizedBox(height: 32),
                    _buttons(context, isBusy, state, isDark, textColor),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buttons(
    BuildContext context,
    bool isBusy,
    ApprovalScreenState state,
    bool isDark,
    Color textColor,
  ) {
    final bloc = context.read<ApprovalScreenBloc>();

    Widget decisionButton({
      required String label,
      required Color color,
      required ApprovalAction action,
      required String logId,
      required VoidCallback onPressed,
    }) {
      final isRunning = isBusy && state.action == action;
      return ElevatedButton(
        onPressed: isBusy ? null : WLog.logged(logId, onPressed),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: isRunning
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton(
          onPressed: isBusy
              ? null
              : WLog.logged(LogId.btnApprovalCancel, () => Navigator.pop(context)),
          style: OutlinedButton.styleFrom(
            foregroundColor: textColor,
            side: BorderSide(
              color: isDark ? AppColors.separatorDark : AppColors.lighterGrey,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('Cancel'),
        ),
        if (request.isPending) ...[
          const SizedBox(width: 12),
          decisionButton(
            label: 'Approve',
            color: AppColors.primaryColor,
            action: ApprovalAction.approve,
            logId: LogId.btnApprovalApprove,
            onPressed: () => bloc.add(ApproveApproval(request)),
          ),
          const SizedBox(width: 12),
          decisionButton(
            label: 'Reject',
            color: AppColors.destructiveRedLight,
            action: ApprovalAction.reject,
            logId: LogId.btnApprovalReject,
            onPressed: () => bloc.add(RejectApproval(request)),
          ),
        ],
      ],
    );
  }

  Widget _actionText(bool isDark) {
    final color = switch (request.actionType) {
      1 => isDark ? Colors.greenAccent : const Color(0xFF4CAF50),
      2 => isDark ? Colors.orangeAccent : const Color(0xFFFF9800),
      3 => isDark ? Colors.redAccent : const Color(0xFFF44336),
      _ => Colors.grey,
    };
    return Text(
      request.actionLabel,
      style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
    );
  }

  Widget _statusBadge() {
    final color = switch (request.status) {
      0 => const Color(0xFFF44336),
      1 => const Color(0xFFC08080),
      2 => const Color(0xFF4CAF50),
      _ => Colors.grey.shade600,
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          request.statusLabel,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _permissions(Color textColor) {
    Widget item(String label, bool value) => Expanded(
      child: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: IgnorePointer(
              child: Checkbox(
                value: value,
                onChanged: (_) {},
                activeColor: AppColors.primaryColor,
                side: const BorderSide(color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: TextStyle(color: textColor, fontSize: 12),
            ),
          ),
        ],
      ),
    );

    return Column(
      children: [
        Row(
          children: [
            item('View Only', request.viewOnly),
            item('Syariah', request.syariah),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            item('Delayed', request.delayed),
            item('VIP', request.vip),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            item('Research', request.research),
            item('Announcement', request.announcement),
          ],
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.content, this.labelColor);

  final String label;
  final Widget content;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: TextStyle(
                color: labelColor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(child: content),
        ],
      ),
    );
  }
}

class _LinkedAccountsSection extends StatelessWidget {
  const _LinkedAccountsSection({required this.request});

  final ApprovalRequest request;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ApprovalLinkedAccountsCubit>();
    return BlocBuilder<
      ApprovalLinkedAccountsCubit,
      ApprovalLinkedAccountsState
    >(
      builder: (context, state) => Column(
        children: [
          _LinkedTile(
            title: 'Linked Account',
            emptyText: 'No Linked Accounts',
            isLoading: state.isLinkedLoading,
            error: state.linkedError,
            onReload: () => cubit.loadLinked(request.loginId),
            accounts: state.linked,
          ),
          const SizedBox(height: 12),
          _LinkedTile(
            title: 'New Linked Account',
            emptyText: 'No New Linked Accounts',
            isLoading: state.isNewLinkedLoading,
            error: state.newLinkedError,
            onReload: () => cubit.loadNewLinked(request.approvalId),
            accounts: state.newLinked,
          ),
        ],
      ),
    );
  }
}

class _LinkedTile extends StatelessWidget {
  const _LinkedTile({
    required this.title,
    required this.emptyText,
    required this.isLoading,
    required this.error,
    required this.onReload,
    required this.accounts,
  });

  final String title;
  final String emptyText;
  final bool isLoading;
  final String error;
  final VoidCallback onReload;
  final List<ApprovalLinkedAccount> accounts;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.black;
    final bgColor = isDark
        ? AppColors.systemBackgroundDark
        : AppColors.backgroundLight;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    );

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        iconColor: textColor,
        collapsedIconColor: textColor,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        backgroundColor: bgColor,
        collapsedBackgroundColor: bgColor,
        shape: shape,
        collapsedShape: shape,
        title: Text(title, style: TextStyle(color: textColor, fontSize: 13)),
        children: [
          Container(
            height: 200,
            padding: const EdgeInsets.all(8),
            child: _content(),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryColor),
      );
    }
    if (error.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.destructiveRedDark),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onReload,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Reload'),
            ),
          ],
        ),
      );
    }
    if (accounts.isEmpty) {
      return Center(
        child: Text(emptyText, style: const TextStyle(color: Colors.grey)),
      );
    }

    TrinaColumn column(
      String title,
      String field,
      double width, {
      TrinaColumnRenderer? renderer,
    }) => TrinaColumn(
      title: title,
      field: field,
      type: TrinaColumnType.text(),
      width: width,
      minWidth: width,
      renderer: renderer,
      readOnly: true,
    );

    final hasActions = accounts.any(
      (account) => account is ApprovalNewLinkedAccount,
    );

    return AppDataGrid(
      key: ValueKey(accounts),
      autoSizeMode: TrinaAutoSizeMode.scale,
      hideUnneededScrollbars: true,
      columns: [
        if (hasActions)
          column(
            'Action Type',
            'action',
            100,
            renderer: (ctx) {
              final action = ctx.cell.value.toString();
              final color = switch (action) {
                'New Link' => Colors.green,
                'Unlink' => Colors.orangeAccent,
                _ => Colors.grey,
              };
              return Text(action, style: TextStyle(color: color, fontSize: 12));
            },
          ),
        column('Account Id', 'accountId', 100),
        column('Name', 'name', 170),
        column('Created', 'created', 130),
        column('Created By', 'createdBy', 100),
      ],
      rows: [
        for (final account in accounts)
          TrinaRow(
            cells: {
              if (account is ApprovalNewLinkedAccount)
                'action': TrinaCell(value: account.actionLabel),
              'accountId': TrinaCell(value: account.accountId),
              'name': TrinaCell(value: account.accountName),
              'created': TrinaCell(
                value: AppDateFormatter.toDayMonthShortYearMinute(
                  account.createdDate,
                ),
              ),
              'createdBy': TrinaCell(value: account.createdBy),
            },
          ),
      ],
    );
  }
}
