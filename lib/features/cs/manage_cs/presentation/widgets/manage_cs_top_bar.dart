import 'package:el_csadmin/core/theme/theme.dart';
import 'package:el_csadmin/core/authorization/app_permission.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/src/app_colors.dart';
import '../../domain/entities/cs_user_suggestion.dart';
import '../bloc/manage_cs_bloc.dart';
import '../bloc/manage_cs_event.dart';
import 'manage_cs_user_form_dialog.dart';

class ManageCsTopBar extends StatelessWidget {
  const ManageCsTopBar({super.key});

  static const double _searchWidth = 320;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ManageCsBloc>();
    final borderColor = Theme.of(context).brightness == Brightness.dark
        ? AppColors.separatorDark
        : AppColors.separatorLight;
    final containerColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.appContainerBackground;
    final hintColor = Theme.of(context).extension<ThemeColors>()?.unselectedLabel;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(
          width: _searchWidth,
          height: 48,
          child: Autocomplete<CsUserSuggestion>(
            displayStringForOption: (option) => option.label,
            optionsBuilder: (value) => bloc.state.suggestions
                .where((item) => item.matches(value.text))
                .take(50),
            onSelected: (option) => bloc.add(SearchCsUser(option.label)),
            fieldViewBuilder: (context, controller, focusNode, _) {
              return TextField(
                controller: controller,
                focusNode: focusNode,
                autofocus: true,
                style: TextStyle(color: textColor, fontSize: 14),
                onChanged: (value) {
                  if (value.trim().isEmpty && bloc.state.query.isNotEmpty) {
                    bloc.add(const SearchCsUser(''));
                  }
                },
                onSubmitted: (value) => bloc.add(SearchCsUser(value)),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: containerColor,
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
              );
            },
            optionsViewBuilder: (context, onSelected, options) {
              return Align(
                alignment: Alignment.topLeft,
                child: Material(
                  color: containerColor,
                  elevation: 6,
                  borderRadius: BorderRadius.circular(10),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: _searchWidth,
                      maxHeight: 260,
                    ),
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final option = options.elementAt(index);
                        final highlighted =
                            AutocompleteHighlightedOption.of(context) == index;
                        return InkWell(
                          onTap: () => onSelected(option),
                          child: Container(
                            color: highlighted
                                ? AppColors.primaryColor.withValues(alpha: 0.15)
                                : null,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Text(
                              option.label,
                              style: TextStyle(color: textColor, fontSize: 13),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        if (AppPermissionGate.canManageCs)
          ElevatedButton.icon(
            onPressed: () => showManageCsUserFormDialog(context),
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
