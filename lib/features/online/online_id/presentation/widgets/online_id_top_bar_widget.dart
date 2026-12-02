import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/core/theme/theme.dart';
import 'package:el_csadmin/features/online/online_id/domain/repositories/online_id_repository.dart';
import 'package:el_csadmin/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../shared/widgets/app_suggestion_field.dart';
import '../../domain/entities/online_user_suggestion.dart';
import '../bloc/online_id_bloc.dart';
import '../bloc/online_id_event.dart';
import 'online_id_print_dialog.dart';

class OnlineIdTopBarWidget extends StatelessWidget {
  const OnlineIdTopBarWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<OnlineIdBloc>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hintColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.unselectedLabel;
    final iconColor = Theme.of(context).iconTheme.color;

    return Row(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => Container(
              height: 45,
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).extension<ThemeColors>()?.appContainerBackground,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isDark
                      ? AppColors.separatorDark
                      : AppColors.separatorLight,
                ),
              ),
              child: AppSuggestionField<OnlineUserSuggestion>(
                autofocus: true,
                optionsMaxWidth: constraints.maxWidth,
                options: (query) => bloc.state.suggestions
                    .where((item) => item.matches(query))
                    .take(50),
                optionLabel: (option) => option.label,
                onSelected: (option) => bloc.add(SearchOnlineIds(option.label)),
                onChanged: (value) {
                  if (value.trim().isEmpty && bloc.state.query.isNotEmpty) {
                    bloc.add(const SearchOnlineIds(''));
                  }
                },
                onSubmitted: (value) => bloc.add(SearchOnlineIds(value)),
                decoration: InputDecoration(
                  hintText: 'Search Login ID / Email...',
                  hintStyle: TextStyle(color: hintColor),
                  suffixIcon: Icon(Icons.search, color: hintColor, size: 20),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        IconButton(
          onPressed: () => showDialog<void>(
            context: context,
            routeSettings: const RouteSettings(name: LogId.mdiOnlinePrint),
            builder: (_) => OnlineIdPrintDialog(
              repository: locator<OnlineIdRepository>(),
            ),
          ),
          icon: Icon(Icons.print, color: iconColor),
          tooltip: 'Print Data',
        ),
      ],
    );
  }
}
