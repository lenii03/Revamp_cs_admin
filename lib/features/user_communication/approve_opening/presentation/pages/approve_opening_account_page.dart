import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../injector.dart';
import '../../../../../shared/widgets/app_palette.dart';
import '../bloc/approve_opening_bloc.dart';
import '../bloc/approve_opening_state.dart';
import '../widgets/approve_opening_action_widget.dart';
import '../widgets/approve_opening_table_widget.dart';

class ApproveOpeningAccountPage extends StatelessWidget {
  const ApproveOpeningAccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return BlocProvider(
      create: (context) => locator<ApproveOpeningBloc>(),
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'User Communication  /  Approve Opening Accounts',
              style: TextStyle(color: palette.subText, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Flexible(
                  child: Text(
                    'Approval Opening Accounts',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                BlocSelector<ApproveOpeningBloc, ApproveOpeningState, int>(
                  selector: (state) => state.staged.length,
                  builder: (context, count) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: palette.control,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        color: palette.subText,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Add the new accounts to this list, then send their opening email.',
              style: TextStyle(color: palette.subText, fontSize: 14),
            ),
            const SizedBox(height: 20),
            const Expanded(child: ApproveOpeningTableWidget()),
            const SizedBox(height: 12),
            const ApproveOpeningActionWidget(),
          ],
        ),
      ),
    );
  }
}
