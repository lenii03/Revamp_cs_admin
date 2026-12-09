import 'package:el_csadmin/features/dashboard/domain/entities/incomplete_credential.dart';
import 'package:el_csadmin/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:el_csadmin/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:el_csadmin/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:el_csadmin/features/dashboard/presentation/widgets/dashboard_pending_approval_widget.dart';
import 'package:el_csadmin/features/dashboard/presentation/widgets/incomplete_credentials_dialog.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_bloc.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../injector.dart';
import '../widgets/dashboard_metric_card.dart';
import '../widgets/dashboard_palette.dart';
import '../widgets/dashboard_recent_activity_widget.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) {
            return locator<ApprovalScreenBloc>()
              ..add(const ApplyApprovalFilters(status: 1));
          },
        ),
        BlocProvider(
          create: (context) =>
              locator<DashboardBloc>()..add(FetchDashboardMetricsEvent()),
        ),
      ],
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 600;
          final summaryTitle = Text(
            'System Summary',
            style: TextStyle(
              fontSize: compact ? 22 : 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          );

          if (compact) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                summaryTitle,
                const SizedBox(height: 16),
                const _DashboardMetricsSection(compact: true),
                const SizedBox(height: 16),
                const SizedBox(
                  height: 360,
                  child: DashboardPendingApprovalWidget(),
                ),
                const SizedBox(height: 16),
                const SizedBox(
                  height: 360,
                  child: DashboardRecentActivityWidget(),
                ),
              ],
            );
          }

          return Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                summaryTitle,
                const SizedBox(height: 24),
                const _DashboardMetricsSection(),
                const SizedBox(height: 16),
                const Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: DashboardPendingApprovalWidget(),
                      ),
                      SizedBox(width: 16),
                      Expanded(flex: 4, child: DashboardRecentActivityWidget()),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DashboardMetricsSection extends StatelessWidget {
  const _DashboardMetricsSection({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = DashboardPalette.of(context);
    return BlocBuilder<DashboardBloc, DashboardState>(
      builder: (context, state) {
        String totalCs = '—';
        String totalUserOnline = '—';
        String totalPending = '—';
        String incompleteCredentials = '—';
        List<IncompleteCredential> incompleteUsers = const [];
        Map<String, String> metricErrors = const {};

        if (state is DashboardLoaded) {
          totalCs = state.totalCs;
          totalUserOnline = state.totalUserOnline;
          totalPending = state.totalPending;
          incompleteCredentials = state.incompleteCredentials;
          incompleteUsers = state.incompleteCredentialUsers;
          metricErrors = state.errors;
        } else if (state is DashboardLoading) {
          totalCs = '...';
          totalUserOnline = '...';
          totalPending = '...';
          incompleteCredentials = '...';
        }

        Widget totalCsCard() => DashboardMetricCard(
          title: 'Total CS',
          value: totalCs,
          errorMessage: metricErrors['totalCs'],
          icon: Icons.support_agent,
          iconColor: palette.accent,
        );
        Widget totalOnlineCard() => DashboardMetricCard(
          title: 'Total Online ID',
          value: totalUserOnline,
          errorMessage: metricErrors['totalOnlineId'],
          icon: Icons.public,
          iconColor: palette.indigo,
        );
        Widget pendingCard() => DashboardMetricCard(
          title: 'Pending Approval',
          value: totalPending,
          errorMessage: metricErrors['totalPending'],
          icon: Icons.pending_actions,
          iconColor: palette.amber,
        );
        Widget incompleteCard() => DashboardMetricCard(
          title: 'Incomplete Credentials',
          value: incompleteCredentials,
          errorMessage: metricErrors['incompleteCredentials'],
          icon: Icons.contact_page_outlined,
          iconColor: palette.pink,
          onViewDetails:
              state is DashboardLoaded &&
                  metricErrors['incompleteCredentials'] == null
              ? () {
                  showDialog<void>(
                    context: context,
                    builder: (_) => IncompleteCredentialsDialog(
                      users: incompleteUsers,
                      onUpdated: () {
                        Future<void>.delayed(
                          const Duration(milliseconds: 500),
                          () {
                            if (!context.mounted) return;
                            context.read<ApprovalScreenBloc>().add(
                              const ApplyApprovalFilters(status: 1),
                            );
                            context.read<DashboardBloc>().add(
                              FetchDashboardMetricsEvent(),
                            );
                          },
                        );
                      },
                    ),
                  );
                }
              : null,
        );

        if (compact) {
          return Column(
            children: [
              Row(children: [totalCsCard()]),
              const SizedBox(height: 12),
              Row(children: [totalOnlineCard()]),
              const SizedBox(height: 12),
              Row(children: [pendingCard()]),
              const SizedBox(height: 12),
              Row(children: [incompleteCard()]),
            ],
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 900) {
              return Row(
                children: [
                  totalCsCard(),
                  const SizedBox(width: 16),
                  totalOnlineCard(),
                  const SizedBox(width: 16),
                  pendingCard(),
                  const SizedBox(width: 16),
                  incompleteCard(),
                ],
              );
            }

            return Column(
              children: [
                Row(
                  children: [
                    totalCsCard(),
                    const SizedBox(width: 16),
                    totalOnlineCard(),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    pendingCard(),
                    const SizedBox(width: 16),
                    incompleteCard(),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}
