import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../shared/widgets/app_pagination_bar.dart';
import '../bloc/approval_bloc.dart';
import '../bloc/approval_event.dart';

class ApprovalPaginationWidget extends StatelessWidget {
  const ApprovalPaginationWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ApprovalScreenBloc>().state;
    final bloc = context.read<ApprovalScreenBloc>();
    return AppPaginationBar(
      page: state.page,
      pageSize: state.pageSize,
      totalItems: state.totalItems,
      totalPages: state.totalPages,
      enabled: !state.isLoading,
      onPageChanged: (page) => bloc.add(ChangeApprovalPage(page)),
      onPageSizeChanged: (size) => bloc.add(ChangeApprovalPageSize(size)),
    );
  }
}
