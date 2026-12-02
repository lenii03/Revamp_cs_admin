import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'update_ui.dart';

/// Red dot on the sidebar icon while an update is waiting.
class UpdateBadge extends StatelessWidget {
  final Widget child;

  const UpdateBadge({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<UpdateCubit, UpdateState, bool>(
      selector: (state) => state.showIndicator,
      builder: (context, show) {
        if (!show) return child;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            child,
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                key: const ValueKey('update-badge'),
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: UpdateColors.of(context).failure,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
