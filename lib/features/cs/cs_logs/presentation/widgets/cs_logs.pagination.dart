import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../shared/widgets/app_pagination_bar.dart';
import '../bloc/cs_logs_bloc.dart';
import '../bloc/cs_logs_event.dart';

class CsLogsPaginationWidget extends StatelessWidget {
  const CsLogsPaginationWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CsLogsBloc>().state;
    final bloc = context.read<CsLogsBloc>();
    return AppPaginationBar(
      page: state.page,
      pageSize: state.pageSize,
      totalItems: state.totalItems,
      totalPages: state.totalPages,
      enabled: !state.isLoading,
      onPageChanged: (page) => bloc.add(ChangeCsLogsPage(page)),
      onPageSizeChanged: (size) => bloc.add(ChangeCsLogsPageSize(size)),
    );
  }
}
