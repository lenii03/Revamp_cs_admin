import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../shared/widgets/app_pagination_bar.dart';
import '../bloc/manage_cs_bloc.dart';
import '../bloc/manage_cs_event.dart';

class ManageCsPaginationWidget extends StatelessWidget {
  const ManageCsPaginationWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ManageCsBloc>().state;
    final bloc = context.read<ManageCsBloc>();
    return AppPaginationBar(
      page: state.page,
      pageSize: state.pageSize,
      totalItems: state.totalItems,
      totalPages: state.totalPages,
      enabled: !state.isLoading,
      onPageChanged: (page) => bloc.add(ChangeCsPage(page)),
      onPageSizeChanged: (size) => bloc.add(ChangeCsPageSize(size)),
    );
  }
}
