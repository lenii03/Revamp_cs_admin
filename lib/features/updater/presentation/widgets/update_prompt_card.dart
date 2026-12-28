import 'dart:async';

import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'update_details_dialog.dart';
import 'update_ui.dart';

/// Bottom-right card shown above the content when an update is available,
/// downloading or ready. Hides itself after [autoHide] unless important.
/// Place it directly in a [Stack].
class UpdatePromptCard extends StatefulWidget {
  final Duration autoHide;

  const UpdatePromptCard({
    super.key,
    this.autoHide = const Duration(seconds: 45),
  });

  @override
  State<UpdatePromptCard> createState() => _UpdatePromptCardState();
}

class _UpdatePromptCardState extends State<UpdatePromptCard> {
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _syncTimer(context.read<UpdateCubit>().state);
  }

  void _syncTimer(UpdateState state) {
    if (!state.showPrompt || state.critical) {
      _hideTimer?.cancel();
      _hideTimer = null;
      return;
    }
    _hideTimer ??= Timer(widget.autoHide, () {
      _hideTimer = null;
      if (mounted) context.read<UpdateCubit>().hidePrompt();
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<UpdateCubit, UpdateState>(
      listenWhen: (p, c) =>
          p.showPrompt != c.showPrompt ||
          p.critical != c.critical ||
          p.status != c.status,
      listener: (context, state) {
        if (state.status == UpdateStatus.ready) {
          // A finished download restarts the auto-hide countdown.
          _hideTimer?.cancel();
          _hideTimer = null;
        }
        _syncTimer(state);
      },
      builder: (context, state) {
        if (!state.showPrompt) return const SizedBox.shrink();
        return Positioned(right: 24, bottom: 24, child: _card(context, state));
      },
    );
  }

  Widget _card(BuildContext context, UpdateState state) {
    final colors = UpdateColors.of(context);
    final release = state.release!;
    final cubit = context.read<UpdateCubit>();
    final ready = state.status == UpdateStatus.ready;
    final downloading = state.status == UpdateStatus.downloading;
    final installing = state.status == UpdateStatus.installing;

    final title = ready
        ? UpdateTexts.promptReady
        : downloading
        ? UpdateTexts.promptDownloading
        : state.critical
        ? UpdateTexts.promptCritical
        : UpdateTexts.promptAvailable;
    final message = ready
        ? UpdateTexts.promptReadyMessage(release.displayVersion)
        : UpdateTexts.promptAvailableMessage(release.displayVersion);

    return Material(
      key: const ValueKey('update-prompt-card'),
      color: colors.container,
      elevation: 8,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 360,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: state.critical ? colors.warning : colors.separator,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  ready ? Icons.sync_rounded : Icons.system_update_alt_rounded,
                  color: ready ? colors.success : colors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: colors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(color: colors.secondaryText, fontSize: 13),
            ),
            if (downloading) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: state.progress,
                color: colors.primary,
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton(
                  onPressed: () => showUpdateDetailsDialog(context),
                  child: const Text(UpdateTexts.details),
                ),
                TextButton(
                  onPressed: cubit.remindLater,
                  child: const Text(UpdateTexts.later),
                ),
                if (ready)
                  ElevatedButton(
                    style: UpdateUi.primaryButton(context),
                    onPressed: cubit.restartToUpdate,
                    child: const Text(UpdateTexts.restart),
                  )
                else if (!downloading && !installing)
                  ElevatedButton(
                    style: UpdateUi.primaryButton(context),
                    onPressed: cubit.install,
                    child: const Text(UpdateTexts.updateNow),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
