import 'dart:async';

import 'package:el_csadmin/core/network/server_config.dart';
import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:el_csadmin/shared/widgets/app_drag_to_move_area.dart';
import 'package:el_csadmin/shared/widgets/app_window_resize_frame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'update_ui.dart';

/// "Update required" screen. Placed in `MaterialApp.builder`, outside the
/// navigator, so it covers the splash, Login and every page and dialog.
/// While locked the app below receives no pointer or keyboard input.
class UpdateForceGate extends StatefulWidget {
  final Widget child;
  final Future<void> Function() onQuit;

  /// Opens the server configuration dialog when the user wants to switch
  /// servers from the forced-update screen. Returns `true` when a new server
  /// was saved.
  final Future<bool?> Function(BuildContext context)? onChangeServer;

  /// Resolves the appcast feed URI after a server change. Defaults to
  /// [ServerConfig.getAppcastUri].
  final Future<Uri?> Function()? resolveFeedUri;

  const UpdateForceGate({
    super.key,
    required this.child,
    required this.onQuit,
    this.onChangeServer,
    this.resolveFeedUri,
  });

  @override
  State<UpdateForceGate> createState() => _UpdateForceGateState();
}

class _UpdateForceGateState extends State<UpdateForceGate> {
  StreamSubscription<UpdateNotice>? _subscription;
  String? _error;

  @override
  void initState() {
    super.initState();
    _subscription = context.read<UpdateCubit>().notices.listen((notice) {
      if (!mounted || !context.read<UpdateCubit>().state.blocksApp) return;
      if (notice == UpdateNotice.showDetails ||
          notice == UpdateNotice.upToDate) {
        return;
      }
      setState(() => _error = UpdateTexts.notice(notice));
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _handleChangeServer(BuildContext gateContext) async {
    final onChangeServer = widget.onChangeServer;
    if (onChangeServer == null) return;
    final saved = await onChangeServer(gateContext);
    if (!mounted || saved != true) return;
    setState(() => _error = null);
    final feed = await (widget.resolveFeedUri ?? ServerConfig.getAppcastUri)();
    if (!mounted) return;
    await context.read<UpdateCubit>().changeFeed(feed);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UpdateCubit, UpdateState>(
      buildWhen: (p, c) => p.blocksApp != c.blocksApp,
      builder: (context, state) {
        final locked = state.blocksApp;
        return Stack(
          fit: StackFit.expand,
          children: [
            ExcludeFocus(
              excluding: locked,
              child: IgnorePointer(ignoring: locked, child: widget.child),
            ),
            if (locked)
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    AppWindowResizeFrame.cornerRadiusOf(context, 20),
                  ),
                  child: HeroControllerScope.none(
                    child: Navigator(
                      onGenerateRoute: (_) => PageRouteBuilder<void>(
                        transitionDuration: Duration.zero,
                        reverseTransitionDuration: Duration.zero,
                        pageBuilder: (gateContext, _, _) => ColoredBox(
                          color: UpdateColors.of(gateContext).inner,
                          child: Stack(
                            children: [
                              LayoutBuilder(
                                builder: (context, constraints) => Center(
                                  child: BlocBuilder<UpdateCubit, UpdateState>(
                                    buildWhen: (p, c) =>
                                        p.blocksApp != c.blocksApp ||
                                        p.status != c.status ||
                                        p.progress != c.progress ||
                                        p.release != c.release,
                                    builder: (context, innerState) {
                                      if (!innerState.blocksApp ||
                                          innerState.release == null) {
                                        return const SizedBox.shrink();
                                      }
                                      return _card(
                                        context,
                                        innerState,
                                        constraints,
                                      );
                                    },
                                  ),
                                ),
                              ),
                              // The window is frameless: keep it movable.
                              const Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                height: 28,
                                child: AppDragToMoveArea(
                                  child: SizedBox.expand(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _card(
    BuildContext context,
    UpdateState state,
    BoxConstraints constraints,
  ) {
    final colors = UpdateColors.of(context);
    final release = state.release!;
    final cubit = context.read<UpdateCubit>();
    final checking = state.status == UpdateStatus.checking;
    final downloading = state.status == UpdateStatus.downloading;
    final ready = state.status == UpdateStatus.ready;
    final installing = state.status == UpdateStatus.installing;
    final compact = constraints.maxHeight < 560;

    final Widget primary;
    if (ready) {
      primary = ElevatedButton(
        style: UpdateUi.primaryButton(context),
        onPressed: () {
          setState(() => _error = null);
          cubit.restartToUpdate();
        },
        child: const Text(UpdateTexts.restart),
      );
    } else if (checking || downloading || installing) {
      primary = const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    } else {
      primary = ElevatedButton(
        style: UpdateUi.primaryButton(context),
        onPressed: () {
          setState(() => _error = null);
          cubit.install();
        },
        child: Text(_error == null ? UpdateTexts.updateNow : UpdateTexts.retry),
      );
    }

    final maxWidth = (constraints.maxWidth - 32).clamp(280.0, 480.0);
    final maxHeight = (constraints.maxHeight - 32).clamp(240.0, 620.0);

    return Material(
      key: const ValueKey('update-force-gate'),
      color: colors.container,
      elevation: 12,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: maxWidth,
        constraints: BoxConstraints(maxHeight: maxHeight),
        padding: EdgeInsets.all(compact ? 20 : 28),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.separator),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.system_update_rounded,
                  color: colors.failure,
                  size: compact ? 26 : 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    UpdateTexts.gateTitle,
                    style: TextStyle(
                      color: colors.text,
                      fontSize: compact ? 19 : 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? 8 : 12),
            Text(
              UpdateTexts.gateMessage(
                release.displayVersion,
                state.current.shortLabel,
              ),
              style: TextStyle(color: colors.text, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              UpdateTexts.gateHint,
              style: TextStyle(color: colors.secondaryText, fontSize: 12),
            ),
            SizedBox(height: compact ? 10 : 16),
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
            if (downloading) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: state.progress,
                color: colors.primary,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                key: const ValueKey('update-force-gate-error'),
                style: TextStyle(color: colors.failure, fontSize: 13),
              ),
            ],
            SizedBox(height: compact ? 12 : 20),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  // Like OLT: the manual route only appears after a failed
                  // download, verify or install, never while one is running.
                  if (_error != null &&
                      !checking &&
                      !downloading &&
                      !installing)
                    TextButton(
                      key: const ValueKey('update-force-gate-manual'),
                      onPressed: () => UpdateUi.open(release.downloadUrl),
                      child: const Text(UpdateTexts.manualDownload),
                    ),
                  if (widget.onChangeServer != null)
                    TextButton(
                      key: const ValueKey('update-force-gate-change-server'),
                      onPressed: (checking || installing)
                          ? null
                          : () => _handleChangeServer(context),
                      child: const Text(UpdateTexts.changeServer),
                    ),
                  TextButton(
                    onPressed: widget.onQuit,
                    child: const Text(UpdateTexts.closeApp),
                  ),
                  primary,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
