import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../core/theme/theme.dart';
import '../bloc/approve_opening_bloc.dart';
import '../bloc/approve_opening_event.dart';
import '../bloc/approve_opening_state.dart';
import 'opening_account_grid.dart';

class ApproveOpeningTableWidget extends StatelessWidget {
  const ApproveOpeningTableWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeColors = Theme.of(context).extension<ThemeColors>();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: themeColors?.appContainerBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.separatorDark : AppColors.separatorLight,
        ),
      ),
      child: BlocBuilder<ApproveOpeningBloc, ApproveOpeningState>(
        buildWhen: (previous, current) => previous.staged != current.staged,
        builder: (context, state) {
          if (state.staged.isEmpty) {
            return Center(
              child: Text(
                'No opening accounts selected.',
                style: TextStyle(color: themeColors?.unselectedLabel),
              ),
            );
          }
          return OpeningAccountGrid(
            accounts: state.staged,
            onSelected: (account) => context.read<ApproveOpeningBloc>().add(
              SelectStagedAccount(account),
            ),
          );
        },
      ),
    );
  }
}
