import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'update_details_dialog.dart';
import 'update_ui.dart';

/// Small header button: download icon, progress ring while downloading,
/// green sync icon when ready. Hidden when there is nothing to install.
class UpdateHeaderButton extends StatelessWidget {
  const UpdateHeaderButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UpdateCubit, UpdateState>(
      buildWhen: (p, c) =>
          p.showIndicator != c.showIndicator ||
          p.status != c.status ||
          p.progress != c.progress ||
          p.critical != c.critical,
      builder: (context, state) {
        if (!state.showIndicator) return const SizedBox.shrink();
        final colors = UpdateColors.of(context);
        final percent = ((state.progress ?? 0) * 100).round();

        final String tooltip;
        final Widget icon;
        switch (state.status) {
          case UpdateStatus.downloading:
            tooltip = UpdateTexts.tooltipDownloading(percent);
            icon = SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                value: state.progress,
                strokeWidth: 2,
                color: colors.primary,
              ),
            );
          case UpdateStatus.ready:
          case UpdateStatus.installing:
            tooltip = UpdateTexts.tooltipReady;
            icon = Icon(
              Icons.published_with_changes_rounded,
              size: 21,
              color: colors.success,
            );
          default:
            tooltip = UpdateTexts.tooltipAvailable;
            icon = Icon(
              Icons.system_update_alt_rounded,
              size: 21,
              color: state.critical ? colors.warning : colors.primary,
            );
        }

        return Tooltip(
          message: tooltip,
          child: InkWell(
            key: const ValueKey('update-header-button'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => showUpdateDetailsDialog(context),
            child: SizedBox(width: 40, height: 40, child: Center(child: icon)),
          ),
        );
      },
    );
  }
}
