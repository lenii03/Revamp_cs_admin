import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../shared/widgets/app_palette.dart';
import '../bloc/approve_opening_bloc.dart';
import '../bloc/approve_opening_event.dart';
import '../bloc/approve_opening_state.dart';
import 'opening_account_grid.dart';

class ApproveOpeningTableWidget extends StatelessWidget {
  const ApproveOpeningTableWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Container(
      width: double.infinity,
      decoration: palette.panel(),
      child: BlocBuilder<ApproveOpeningBloc, ApproveOpeningState>(
        buildWhen: (previous, current) => previous.staged != current.staged,
        builder: (context, state) {
          if (state.staged.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: palette.control,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.person_add_alt_1_outlined,
                        color: palette.subText,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'No opening accounts selected.',
                      style: TextStyle(
                        color: palette.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Press Add to pick the accounts that should get the opening email.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: palette.subText, fontSize: 13),
                    ),
                  ],
                ),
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
