import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../shared/widgets/app_pagination_bar.dart';
import '../bloc/online_id_bloc.dart';
import '../bloc/online_id_event.dart';

class OnlineIdPaginationWidget extends StatelessWidget {
  const OnlineIdPaginationWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OnlineIdBloc>().state;
    final bloc = context.read<OnlineIdBloc>();
    return AppPaginationBar(
      page: state.page,
      pageSize: state.pageSize,
      totalItems: state.totalItems,
      totalPages: state.totalPages,
      enabled: !state.isLoading,
      onPageChanged: (page) => bloc.add(ChangeOnlineIdPage(page)),
      onPageSizeChanged: (size) => bloc.add(ChangeOnlineIdPageSize(size)),
    );
  }
}
