import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/core/theme/theme.dart';
import 'package:el_csadmin/core/authorization/app_permission.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../shared/widgets/app_suggestion_field.dart';
import '../../domain/entities/cs_user_suggestion.dart';
import '../bloc/manage_cs_bloc.dart';
import '../bloc/manage_cs_event.dart';
import 'manage_cs_user_form_dialog.dart';

class ManageCsTopBar extends StatelessWidget {
  const ManageCsTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ManageCsBloc>();
    final borderColor = Theme.of(context).brightness == Brightness.dark
        ? AppColors.separatorDark
        : AppColors.separatorLight;
    final hintColor = Theme.of(context).extension<ThemeColors>()?.unselectedLabel;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(
          width: 320,
          height: 48,
          child: AppSuggestionField<CsUserSuggestion>(
            autofocus: true,
            options: (query) => bloc.state.suggestions
                .where((item) => item.matches(query))
                .take(50),
            optionLabel: (option) => option.label,
            onSelected: (option) => bloc.add(SearchCsUser(option.label)),
            onChanged: (value) {
              if (value.trim().isEmpty && bloc.state.query.isNotEmpty) {
                bloc.add(const SearchCsUser(''));
              }
            },
            onSubmitted: (value) => bloc.add(SearchCsUser(value)),
            decoration: InputDecoration(
              filled: true,
              fillColor: Theme.of(
                context,
              ).extension<ThemeColors>()?.appContainerBackground,
              hintText: 'Search',
              hintStyle: TextStyle(color: hintColor),
              prefixIcon: Icon(Icons.search, color: hintColor, size: 20),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AppColors.primaryColor,
                  width: 1.5,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),

        if (AppPermissionGate.canManageCs)
          ElevatedButton.icon(
            onPressed: WLog.logged(
              LogId.btnCsAdd,
              () => showManageCsUserFormDialog(context),
            ),
            icon: const Icon(Icons.add, color: Colors.white, size: 20),
            label: const Text(
              "Add New User",
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
      ],
    );
  }
}
