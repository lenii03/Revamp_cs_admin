import 'package:el_csadmin/features/updater/domain/entities/appcast_release.dart';
import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../widgets/update_details_dialog.dart';
import '../widgets/update_ui.dart';

/// Sidebar "Updates" page (like the Monitoring app): current status, a
/// check button and the last releases.
class UpdatesPage extends StatefulWidget {
  const UpdatesPage({super.key});

  /// Releases shown in "Update history". Display only: the update check
  /// still reads the whole appcast.
  static const historyLimit = 5;

  @override
  State<UpdatesPage> createState() => _UpdatesPageState();
}

class _UpdatesPageState extends State<UpdatesPage> {
  @override
  void initState() {
    super.initState();
    final cubit = context.read<UpdateCubit>();
    final checkedAt = cubit.state.checkedAt;
    if (cubit.isSupported &&
        (checkedAt == null ||
            DateTime.now().difference(checkedAt) >
                const Duration(minutes: 1))) {
      cubit.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = UpdateColors.of(context);
    return BlocBuilder<UpdateCubit, UpdateState>(
      builder: (context, state) {
        return ListView(
          padding: const EdgeInsets.all(32),
          children: [
            Text(
              UpdateTexts.title,
              style: TextStyle(
                color: colors.text,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              UpdateTexts.subtitle,
              style: TextStyle(color: colors.secondaryText, fontSize: 13),
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _statusCard(context, state, colors),
                    const SizedBox(height: 28),
                    Text(
                      UpdateTexts.historyTitle,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _history(context, state, colors),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  BoxDecoration _cardDecoration(UpdateColors colors) => BoxDecoration(
    color: colors.container,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: colors.separator),
  );

  Widget _statusCard(
    BuildContext context,
    UpdateState state,
    UpdateColors colors,
  ) {
    final cubit = context.read<UpdateCubit>();
    final checking = state.status == UpdateStatus.checking;
    final release = state.release;

    final (IconData icon, Color color) = switch (state.status) {
      UpdateStatus.upToDate => (Icons.check_circle_rounded, colors.success),
      UpdateStatus.available => (
        Icons.system_update_alt_rounded,
        colors.primary,
      ),
      UpdateStatus.downloading => (Icons.downloading_rounded, colors.primary),
      UpdateStatus.ready ||
      UpdateStatus.installing => (Icons.sync_rounded, colors.success),
      UpdateStatus.failed => (Icons.error_outline_rounded, colors.failure),
      _ => (Icons.info_outline_rounded, colors.secondaryText),
    };

    final actions = <Widget>[
      if (state.status == UpdateStatus.available && release != null) ...[
        TextButton(
          onPressed: () => showUpdateDetailsDialog(context),
          child: const Text(UpdateTexts.details),
        ),
        ElevatedButton(
          style: UpdateUi.primaryButton(context),
          onPressed: cubit.install,
          child: const Text(UpdateTexts.updateNow),
        ),
      ],
      if (state.status == UpdateStatus.downloading)
        OutlinedButton(
          onPressed: cubit.cancelDownload,
          child: const Text(UpdateTexts.cancel),
        ),
      if (state.status == UpdateStatus.ready)
        ElevatedButton(
          style: UpdateUi.primaryButton(context),
          onPressed: cubit.restartToUpdate,
          child: const Text(UpdateTexts.restart),
        ),
      OutlinedButton.icon(
        key: const ValueKey('update-check-button'),
        onPressed: checking || !state.isSupported ? null : cubit.refresh,
        icon: checking
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.refresh_rounded, size: 18),
        label: const Text(UpdateTexts.checkNow),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(colors),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      UpdateTexts.status(state),
                      key: const ValueKey('update-status-text'),
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (state.status == UpdateStatus.available &&
                        release != null &&
                        release.sizeInBytes > 0)
                      Text(
                        '${UpdateTexts.size}: '
                        '${UpdateUi.formatBytes(release.sizeInBytes)}',
                        style: TextStyle(
                          color: colors.secondaryText,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (state.status == UpdateStatus.downloading) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: state.progress,
              color: colors.primary,
            ),
          ],
          const SizedBox(height: 14),
          _info(colors, UpdateTexts.installedVersion, state.current.label),
          _info(
            colors,
            UpdateTexts.lastChecked,
            UpdateUi.formatDateTime(state.checkedAt),
          ),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ),
    );
  }

  Widget _info(UpdateColors colors, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(color: colors.secondaryText, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: colors.text,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _history(
    BuildContext context,
    UpdateState state,
    UpdateColors colors,
  ) {
    if (state.history.isEmpty) {
      return Text(
        UpdateTexts.historyEmpty,
        style: TextStyle(color: colors.secondaryText, fontSize: 13),
      );
    }
    final shown = state.history.take(UpdatesPage.historyLimit).toList();
    return Column(
      children: [
        for (var i = 0; i < shown.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _historyItem(context, state, colors, shown[i], i == 0),
          ),
      ],
    );
  }

  Widget _historyItem(
    BuildContext context,
    UpdateState state,
    UpdateColors colors,
    AppcastRelease release,
    bool isLatest,
  ) {
    final isInstalled = release.version == state.current;
    final forced = release.isForced;
    final critical = !forced && release.isCritical;

    return Container(
      decoration: _cardDecoration(colors),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: PageStorageKey('update-history-${release.version.full}'),
            initiallyExpanded: isLatest,
            tilePadding: const EdgeInsets.symmetric(horizontal: 16),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            // Default is Alignment.center: the notes column would shrink to
            // its text and float in the middle of the card.
            expandedAlignment: Alignment.centerLeft,
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            title: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  release.displayVersion,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (isInstalled)
                  UpdateTag(
                    label: UpdateTexts.tagInstalled,
                    color: colors.success,
                  ),
                if (isLatest)
                  UpdateTag(
                    label: UpdateTexts.tagLatest,
                    color: colors.primary,
                  ),
                if (forced)
                  UpdateTag(
                    label: UpdateTexts.tagForced,
                    color: colors.failure,
                  ),
                if (critical)
                  UpdateTag(
                    label: UpdateTexts.tagCritical,
                    color: colors.warning,
                  ),
              ],
            ),
            subtitle: Text(
              UpdateUi.formatDate(release.publishedAt),
              style: TextStyle(color: colors.secondaryText, fontSize: 12),
            ),
            children: [
              SizedBox(
                width: double.infinity,
                child: UpdateNotesText(UpdateUi.notesOf(release)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
