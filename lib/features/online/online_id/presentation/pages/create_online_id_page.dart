import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_event.dart';
import 'package:el_csadmin/features/online/online_id/presentation/widgets/online_id_action_buttons_widget.dart';
import 'package:el_csadmin/features/online/online_id/presentation/widgets/online_id_pagination_widget.dart';
import 'package:el_csadmin/features/online/online_id/presentation/widgets/online_id_table_widget.dart';
import 'package:el_csadmin/features/online/online_id/presentation/widgets/online_id_top_bar_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../injector.dart';
import '../bloc/online_id_bloc.dart';
import '../bloc/online_id_state.dart';
import '../widgets/online_id_action_feedback.dart';
import '../widgets/online_id_shortcuts.dart';

class CreateOnlineIdPage extends StatelessWidget {
  const CreateOnlineIdPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => locator<OnlineIdBloc>()
        ..add(const FetchOnlineIds())
        ..add(const LoadOnlineUserSuggestions()),
      child: BlocListener<OnlineIdBloc, OnlineIdState>(
        // Add and edit report from their own dialog.
        listenWhen: (previous, current) =>
            current.action != OnlineIdAction.add &&
            current.action != OnlineIdAction.edit &&
            previous.actionStatus == OnlineIdActionStatus.inProgress &&
            current.actionStatus != OnlineIdActionStatus.inProgress,
        listener: showOnlineIdActionResult,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 700;
            final padding = compact ? 12.0 : 32.0;
            final spacing = compact ? 12.0 : 24.0;
            return Padding(
              padding: EdgeInsets.all(padding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const OnlineIdTopBarWidget(),
                  SizedBox(height: spacing),
                  const Expanded(
                    child: OnlineIdShortcuts(child: OnlineIdTableWidget()),
                  ),
                  const OnlineIdPaginationWidget(),
                  const OnlineIdActionButtonsWidget(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
