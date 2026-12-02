import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'update_details_dialog.dart';
import 'update_ui.dart';

/// Small pill on the Login page when a newer version is known, like
/// AppUpdateLoginNotice in the OLT app. Opens the update details. Hidden
/// when there is nothing to install or a required update covers the app.
class UpdateLoginNotice extends StatelessWidget {
  const UpdateLoginNotice({
    super.key,
    this.padding = const EdgeInsets.only(top: 10),
  });

  final EdgeInsetsGeometry padding;

  static bool visibleFor(UpdateState state) =>
      state.showIndicator && !state.blocksApp && state.release != null;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UpdateCubit, UpdateState>(
      buildWhen: (p, c) =>
          visibleFor(p) != visibleFor(c) ||
          p.release != c.release ||
          p.critical != c.critical ||
          p.status != c.status,
      builder: (context, state) {
        final release = state.release;
        if (!visibleFor(state) || release == null) {
          return const SizedBox.shrink();
        }
        final colors = UpdateColors.of(context);
        final ready =
            state.status == UpdateStatus.ready ||
            state.status == UpdateStatus.installing;
        final accent = ready
            ? colors.success
            : state.critical
            ? colors.warning
            : colors.primary;
        final version = release.version.shortLabel;
        final label = ready
            ? UpdateTexts.loginNoticeReady(version)
            : UpdateTexts.loginNoticeAvailable(version);
        return Padding(
          padding: padding,
          child: Center(
            child: Material(
              key: const ValueKey('update-login-notice'),
              color: accent.withValues(alpha: 0.08),
              shape: StadiumBorder(
                side: BorderSide(color: accent.withValues(alpha: 0.4)),
              ),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => showUpdateDetailsDialog(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        ready
                            ? Icons.published_with_changes_rounded
                            : Icons.system_update_alt_rounded,
                        size: 14,
                        color: accent,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: colors.text),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        UpdateTexts.details,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
