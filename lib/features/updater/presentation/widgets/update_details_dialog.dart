import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/widgets/app_dialog_button.dart';

import 'update_ui.dart';

/// Opens the release details dialog (once at a time).
Future<void> showUpdateDetailsDialog(BuildContext context) async {
  final cubit = context.read<UpdateCubit>();
  if (cubit.state.detailsOpen || !cubit.state.hasUpdate) return;
  cubit.detailsOpened();
  try {
    await showDialog<void>(
      context: context,
      builder: (_) =>
          BlocProvider.value(value: cubit, child: const UpdateDetailsDialog()),
    );
  } finally {
    if (!cubit.isClosed) cubit.detailsClosed();
  }
}

class UpdateDetailsDialog extends StatelessWidget {
  const UpdateDetailsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<UpdateCubit, UpdateState>(
      listenWhen: (p, c) => p.hasUpdate && !c.hasUpdate,
      listener: (context, state) => Navigator.of(context).maybePop(),
      builder: (context, state) {
        final release = state.release;
        if (release == null) return const SizedBox.shrink();
        final colors = UpdateColors.of(context);
        final downloading = state.status == UpdateStatus.downloading;

        return Dialog(
          backgroundColor: colors.container,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colors.separator),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 600),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.system_update_alt_rounded,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          UpdateTexts.detailsTitle(release.displayVersion),
                          style: TextStyle(
                            color: colors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (state.forced)
                        UpdateTag(
                          label: UpdateTexts.tagForced,
                          color: colors.failure,
                        )
                      else if (state.critical)
                        UpdateTag(
                          label: UpdateTexts.tagCritical,
                          color: colors.warning,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _info(
                    colors,
                    UpdateTexts.currentVersion,
                    state.current.label,
                  ),
                  _info(colors, UpdateTexts.newVersion, release.version.label),
                  _info(
                    colors,
                    UpdateTexts.published,
                    UpdateUi.formatDate(release.publishedAt),
                  ),
                  _info(
                    colors,
                    UpdateTexts.size,
                    UpdateUi.formatBytes(release.sizeInBytes),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.inner,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colors.separator),
                      ),
                      child: SingleChildScrollView(
                        child: UpdateNotesText(UpdateUi.notesOf(release)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (release.releaseNotesUrl != null)
                        TextButton.icon(
                          onPressed: () =>
                              UpdateUi.open(release.releaseNotesUrl!),
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: const Text(UpdateTexts.fullNotes),
                        ),
                      TextButton.icon(
                        onPressed: () => UpdateUi.open(release.downloadUrl),
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: const Text(UpdateTexts.manualDownload),
                      ),
                    ],
                  ),
                  if (downloading) ...[
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: state.progress,
                      color: colors.primary,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    state.critical
                        ? UpdateTexts.hintCritical
                        : UpdateTexts.hintRestart,
                    style: TextStyle(color: colors.secondaryText, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  _buttons(context, state),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _info(UpdateColors colors, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 130,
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

  Widget _buttons(BuildContext context, UpdateState state) {
    final cubit = context.read<UpdateCubit>();
    void close() => Navigator.of(context).maybePop();
    final buttons = <Widget>[];

    AppDialogButton later({bool remind = false}) => AppDialogButton(
      label: UpdateTexts.later,
      type: AppDialogButtonType.secondary,
      onPressed: () {
        if (remind) cubit.remindLater();
        close();
      },
    );

    switch (state.status) {
      case UpdateStatus.downloading:
        buttons.addAll([
          later(),
          AppDialogButton(
            label: UpdateTexts.cancel,
            type: AppDialogButtonType.secondary,
            onPressed: cubit.cancelDownload,
          ),
        ]);
      case UpdateStatus.ready:
        buttons.addAll([
          later(remind: true),
          AppDialogButton(
            label: UpdateTexts.restart,
            onPressed: () {
              close();
              cubit.restartToUpdate();
            },
          ),
        ]);
      case UpdateStatus.installing:
        buttons.add(
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      default:
        if (!state.critical) {
          buttons.add(
            AppDialogButton(
              label: UpdateTexts.skip,
              type: AppDialogButtonType.secondary,
              onPressed: () {
                cubit.skipRelease();
                close();
              },
            ),
          );
        }
        buttons.addAll([
          later(remind: true),
          AppDialogButton(
            label: UpdateTexts.updateNow,
            onPressed: cubit.install,
          ),
        ]);
    }
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: AppDialogButton.gap,
      runSpacing: 8,
      children: buttons,
    );
  }
}
