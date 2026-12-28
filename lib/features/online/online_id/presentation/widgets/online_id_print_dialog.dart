import 'package:el_csadmin/core/logging/w_log.dart';
import 'dart:typed_data';

import 'package:el_csadmin/core/theme/src/app_colors.dart';
import 'package:el_csadmin/data/local/session_service.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user_query.dart';
import 'package:el_csadmin/features/online/online_id/domain/repositories/online_id_repository.dart';
import 'package:el_csadmin/injector.dart';
import 'package:el_csadmin/shared/widgets/app_dialog_button.dart';
import 'package:el_csadmin/shared/widgets/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class OnlineIdPrintDialog extends StatefulWidget {
  final OnlineIdRepository repository;

  const OnlineIdPrintDialog({super.key, required this.repository});

  @override
  State<OnlineIdPrintDialog> createState() => _OnlineIdPrintDialogState();
}

class _OnlineIdPrintDialogState extends State<OnlineIdPrintDialog> {
  final _formKey = GlobalKey<FormState>();
  final _pageController = TextEditingController(text: '1');
  final _perPageController = TextEditingController(text: '30');
  final _searchController = TextEditingController();
  List<OnlineUser> _searchOptions = const [];
  bool _isLoadingSearchOptions = true;
  bool _isPrinting = false;
  bool _printAll = false;

  @override
  void initState() {
    super.initState();
    _loadSearchOptions();
  }

  Future<void> _loadSearchOptions() async {
    final result = await widget.repository.fetchOnlineIds(
      const OnlineUserQuery(page: 1, size: 1000),
    );
    if (!mounted) return;
    result.fold(
      (_) => setState(() => _isLoadingSearchOptions = false),
      (data) => setState(() {
        _searchOptions = data.items;
        _isLoadingSearchOptions = false;
      }),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _perPageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _print() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isPrinting = true);
    final page = _printAll ? 1 : int.parse(_pageController.text);
    final perPage = _printAll ? 100 : int.parse(_perPageController.text);
    final search = _searchController.text.trim();
    final result = _printAll
        ? await _fetchAllOnlineIds(search)
        : await _fetchOnlineIdsPage(page, perPage, search);

    if (!mounted) return;
    if (result.error != null) {
      setState(() => _isPrinting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to retrieve print data: ${result.error}'),
          backgroundColor: AppColors.destructiveRedDark,
        ),
      );
      return;
    }

    final data = result.data;
    if (data.isEmpty) {
      setState(() => _isPrinting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No data available to print.')),
      );
      return;
    }

    try {
      final navigator = Navigator.of(context);
      setState(() => _isPrinting = false);
      navigator.pop();
      await showDialog<void>(
        context: navigator.context,
        routeSettings: const RouteSettings(name: LogId.mdiOnlinePreview),
        barrierDismissible: false,
        builder: (_) => _OnlineIdPdfPreviewDialog(
          fileName: _printAll
              ? 'All_Online_Users.pdf'
              : 'Online_User_Page_$page.pdf',
          buildPdf: (pageFormat) => _buildPdf(
            data,
            page,
            perPage,
            search,
            pageFormat,
            printAll: _printAll,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isPrinting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create PDF preview: $error'),
          backgroundColor: AppColors.destructiveRedDark,
        ),
      );
    }
  }

  Future<({String? error, List<OnlineUser> data})> _fetchOnlineIdsPage(
    int page,
    int perPage,
    String search,
  ) async {
    String? error;
    List<OnlineUser> data = const [];
    final result = await widget.repository.fetchOnlineIds(
      OnlineUserQuery.fromSearch(search, page: page, size: perPage),
    );
    result.fold((value) => error = value, (value) => data = value.items);
    return (error: error, data: data);
  }

  Future<({String? error, List<OnlineUser> data})> _fetchAllOnlineIds(
    String search,
  ) async {
    const batchSize = 100;
    const maximumPages = 1000;
    final allData = <OnlineUser>[];
    final collectedLoginIds = <String>{};

    for (var page = 1; page <= maximumPages; page++) {
      final result = await _fetchOnlineIdsPage(page, batchSize, search);
      if (result.error != null) return result;
      if (result.data.isEmpty) return (error: null, data: allData);

      final newData = result.data
          .where((item) => collectedLoginIds.add(item.loginId))
          .toList();
      allData.addAll(newData);
      if (result.data.isNotEmpty && newData.isEmpty) {
        return (error: null, data: allData);
      }
    }

    return (
      error: 'The print limit was reached. Please use a search filter.',
      data: allData,
    );
  }

  Future<Uint8List> _buildPdf(
    List<OnlineUser> data,
    int page,
    int perPage,
    String search,
    PdfPageFormat pageFormat, {
    required bool printAll,
  }) async {
    final document = pw.Document();
    final createdBy = locator<SessionService>().read(SessionKey.loginId);
    document.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(24),
        header: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Online User Report',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Search: ${search.isEmpty ? '-' : search}    '
              'Created By: ${createdBy.isEmpty ? 'admin' : createdBy}    '
              '${printAll ? 'Scope: All Data (${data.length} records)' : 'Page: $page    Per Page: $perPage'}',
              style: const pw.TextStyle(fontSize: 9),
            ),
            pw.SizedBox(height: 12),
          ],
        ),
        build: (_) => [
          _buildPermissionLegend(),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Login ID',
              'Email',
              'Login Type',
              'Status',
              'PWD Retry',
              'PIN Retry',
              'Account Expired',
              'Created At',
              'Sales / Branch',
              'Permissions',
            ],
            data: data
                .map(
                  (item) => [
                    item.loginId,
                    item.email,
                    item.loginTypeLabel,
                    item.statusLabel,
                    item.errorPwdRetry.toString(),
                    item.errorPinRetry.toString(),
                    item.accountExpired.isEmpty
                        ? 'Never Expired'
                        : item.accountExpired,
                    item.created,
                    item.salesId,
                    item.permissions.toString(),
                  ],
                )
                .toList(),
            headerStyle: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.indigo),
            cellStyle: const pw.TextStyle(fontSize: 7),
            cellPadding: const pw.EdgeInsets.all(4),
            border: pw.TableBorder.all(color: PdfColors.grey400, width: .5),
          ),
        ],
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8),
          ),
        ),
      ),
    );
    return document.save();
  }

  pw.Widget _buildPermissionLegend() {
    const permissions = [
      ['1', 'View Only'],
      ['2', 'Syariah'],
      ['4', 'Delayed'],
      ['8', 'VIP'],
      ['16', 'Research'],
      ['32', 'Announcement'],
    ];
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 130,
          child: pw.TableHelper.fromTextArray(
            headers: const ['Value', 'Feature'],
            data: permissions,
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.deepPurple100,
            ),
            headerStyle: pw.TextStyle(
              fontSize: 7,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 7),
            cellPadding: const pw.EdgeInsets.all(2),
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: pw.Text(
            'Note\n'
            'The permission value is calculated by adding up the values of '
            'the active features.\n'
            'Value 0: No features are active.\n'
            'Value 63: All features are active.\n'
            'Value 14: Syariah, Delayed, and VIP features are active '
            '(2 + 4 + 8).',
            style: const pw.TextStyle(fontSize: 7),
          ),
        ),
      ],
    );
  }

  String? _positiveNumberValidator(String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    if (number == null || number < 1) return 'Must be greater than 0';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final background = palette.isDark
        ? AppColors.systemGroupedBackgroundDark
        : AppColors.white;
    final fieldStyle = TextStyle(color: palette.text, fontSize: 14);

    return Dialog(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: palette.border),
      ),
      child: SizedBox(
        width: 560,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.print_outlined,
                        color: palette.accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Print Data',
                            style: TextStyle(
                              color: palette.text,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Online ID list as a PDF report.',
                            style: TextStyle(
                              color: palette.subText,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: _isPrinting
                          ? null
                          : () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: palette.subText),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _label('Print Scope', palette),
                Row(
                  children: [
                    Expanded(
                      child: _ScopeOption(
                        icon: Icons.description_outlined,
                        title: 'Current Page',
                        subtitle: 'One page of the list',
                        selected: !_printAll,
                        onTap: _isPrinting
                            ? null
                            : () => setState(() => _printAll = false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ScopeOption(
                        icon: Icons.library_books_outlined,
                        title: 'All Data',
                        subtitle: 'Every online ID',
                        selected: _printAll,
                        onTap: _isPrinting
                            ? null
                            : () => setState(() => _printAll = true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // Page and Per Page only matter for Current Page.
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: _printAll ? 0.45 : 1,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Page', palette),
                            TextFormField(
                              controller: _pageController,
                              autofocus: true,
                              enabled: !_printAll,
                              keyboardType: TextInputType.number,
                              style: fieldStyle,
                              validator: _printAll
                                  ? null
                                  : _positiveNumberValidator,
                              decoration: _inputDecoration(
                                palette,
                                'Insert Page',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Per Page', palette),
                            TextFormField(
                              controller: _perPageController,
                              enabled: !_printAll,
                              keyboardType: TextInputType.number,
                              style: fieldStyle,
                              validator: _printAll
                                  ? null
                                  : _positiveNumberValidator,
                              decoration: _inputDecoration(
                                palette,
                                'Insert Per Page',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _label('Search', palette),
                DropdownMenu<OnlineUser>(
                  controller: _searchController,
                  expandedInsets: EdgeInsets.zero,
                  enableFilter: true,
                  enableSearch: true,
                  requestFocusOnTap: true,
                  textStyle: fieldStyle,
                  hintText: _isLoadingSearchOptions
                      ? 'Loading data...'
                      : 'Search Login ID / Email',
                  menuHeight: 240,
                  leadingIcon: Icon(
                    Icons.search_rounded,
                    color: palette.subText,
                    size: 18,
                  ),
                  trailingIcon: _isLoadingSearchOptions
                      ? Padding(
                          padding: const EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: palette.accent,
                            ),
                          ),
                        )
                      : Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: palette.subText,
                        ),
                  inputDecorationTheme: InputDecorationTheme(
                    isDense: true,
                    filled: true,
                    fillColor: palette.control,
                    hintStyle: TextStyle(color: palette.subText, fontSize: 13),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    border: _outline(palette.border),
                    enabledBorder: _outline(palette.border),
                    focusedBorder: _outline(palette.accent, 1.4),
                  ),
                  menuStyle: MenuStyle(
                    backgroundColor: WidgetStatePropertyAll(palette.surface),
                  ),
                  dropdownMenuEntries: _searchOptions
                      .map(
                        (option) => DropdownMenuEntry(
                          value: option,
                          label: '${option.loginId} - ${option.email}',
                        ),
                      )
                      .toList(),
                  onSelected: (option) {
                    if (option == null) return;
                    _searchController.text =
                        '${option.loginId} - ${option.email}';
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  'Leave empty to print without a filter.',
                  style: TextStyle(color: palette.subText, fontSize: 12),
                ),
                const SizedBox(height: 24),
                AppDialogActions(
                  alignment: MainAxisAlignment.end,
                  children: [
                    AppDialogButton(
                      label: 'Close',
                      type: AppDialogButtonType.secondary,
                      onPressed: _isPrinting
                          ? null
                          : WLog.logged(
                              LogId.btnOnlinePrintClose,
                              () => Navigator.pop(context),
                            ),
                    ),
                    AppDialogButton(
                      label: 'Submit',
                      loading: _isPrinting,
                      onPressed: WLog.logged(
                        LogId.btnOnlinePrintSubmit,
                        _print,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text, AppPalette palette) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        color: palette.subText,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    ),
  );

  OutlineInputBorder _outline(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppPalette.controlRadius),
        borderSide: BorderSide(color: color, width: width),
      );

  InputDecoration _inputDecoration(AppPalette palette, String hint) {
    return InputDecoration(
      isDense: true,
      hintText: hint,
      hintStyle: TextStyle(color: palette.subText, fontSize: 13),
      filled: true,
      fillColor: palette.control,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: _outline(palette.border),
      enabledBorder: _outline(palette.border),
      disabledBorder: _outline(palette.border.withValues(alpha: 0.5)),
      focusedBorder: _outline(palette.accent, 1.4),
      errorBorder: _outline(palette.error),
      focusedErrorBorder: _outline(palette.error, 1.4),
    );
  }
}

/// One choice of the print scope: a selectable card with an icon, a title,
/// a short hint and a radio mark.
class _ScopeOption extends StatelessWidget {
  const _ScopeOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected
                  ? palette.accent.withValues(
                      alpha: palette.isDark ? 0.12 : 0.08,
                    )
                  : palette.control,
              borderRadius: borderRadius,
              border: Border.all(
                color: selected ? palette.accent : palette.border,
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? palette.accent : palette.subText,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: palette.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: palette.subText, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 18,
                  color: selected ? palette.accent : palette.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnlineIdPdfPreviewDialog extends StatelessWidget {
  final String fileName;
  final Future<Uint8List> Function(PdfPageFormat pageFormat) buildPdf;

  const _OnlineIdPdfPreviewDialog({
    required this.fileName,
    required this.buildPdf,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppColors.systemGroupedBackgroundDark
        : AppColors.white;
    final textColor = isDark ? Colors.white : AppColors.black;
    final palette = AppPalette.of(context);
    final screenSize = MediaQuery.sizeOf(context);

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: palette.border),
      ),
      child: SizedBox(
        width: screenSize.width * .82,
        height: screenSize.height * .82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 10, 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.picture_as_pdf_outlined,
                      color: palette.accent,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Report Online User Preview',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.subText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: palette.subText),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: palette.border),
            Expanded(
              child: PdfPreview(
                build: buildPdf,
                initialPageFormat: PdfPageFormat.a4.landscape,
                pdfFileName: fileName,
                allowPrinting: true,
                allowSharing: false,
                canChangeOrientation: false,
                canChangePageFormat: true,
                canDebug: false,
                actionBarTheme: PdfActionBarTheme(
                  backgroundColor: background,
                  iconColor: textColor,
                  height: 52,
                  elevation: 0,
                  actionSpacing: 8,
                  alignment: WrapAlignment.center,
                  textStyle: TextStyle(color: textColor, fontSize: 13),
                ),
                scrollViewDecoration: BoxDecoration(
                  color: isDark
                      ? AppColors.black.withValues(alpha: .35)
                      : AppColors.separatorLight,
                ),
                loadingWidget: Center(
                  child: CircularProgressIndicator(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
