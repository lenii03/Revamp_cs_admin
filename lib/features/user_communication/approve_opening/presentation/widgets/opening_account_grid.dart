import 'package:flutter/material.dart';
import 'package:trina_grid/trina_grid.dart';

import '../../../../../shared/widgets/app_data_grid.dart';
import '../../domain/entities/opening_account.dart';

/// The account table used by the page and by the Add dialog.
class OpeningAccountGrid extends StatelessWidget {
  const OpeningAccountGrid({
    super.key,
    required this.accounts,
    required this.onSelected,
    this.highlightFirstRow = false,
  });

  final List<OpeningAccount> accounts;
  final ValueChanged<OpeningAccount> onSelected;
  final bool highlightFirstRow;

  @override
  Widget build(BuildContext context) {
    TrinaColumn column(
      String title,
      String field,
      double width, {
      TrinaColumnFrozen frozen = TrinaColumnFrozen.none,
    }) => TrinaColumn(
      frozen: frozen,
      title: title,
      field: field,
      type: TrinaColumnType.text(),
      width: width,
      minWidth: width,
      readOnly: true,
    );

    // Identity keys: the row index changes when a column is sorted.
    final accountsByRow = Map<TrinaRow, OpeningAccount>.identity();
    final rows = accounts.map((item) {
      final row = TrinaRow(
        cells: {
          'loginId': TrinaCell(value: item.loginId),
          'custId': TrinaCell(value: item.custId),
          'name': TrinaCell(value: item.name),
          'rdnAccount': TrinaCell(value: item.rdnAccount),
          'rdnBank': TrinaCell(value: item.rdnBank),
          'investorNo': TrinaCell(value: item.investorNo),
          'kseiId': TrinaCell(value: item.kseiId),
          'email': TrinaCell(value: item.email),
        },
      );
      accountsByRow[row] = item;
      return row;
    }).toList();

    return AppDataGrid(
      key: ValueKey(accounts),
      mode: TrinaGridMode.selectWithOneTap,
      columns: [
        column('Login Id', 'loginId', 100, frozen: TrinaColumnFrozen.start),
        column('Account Id', 'custId', 120, frozen: TrinaColumnFrozen.start),
        column('Name', 'name', 200, frozen: TrinaColumnFrozen.start),
        column('RDN Account', 'rdnAccount', 150),
        column('RDN Bank', 'rdnBank', 120),
        column('Investor No', 'investorNo', 150),
        column('KSEI Id', 'kseiId', 120),
        column('Email', 'email', 200),
      ],
      rows: rows,
      autoSizeMode: TrinaAutoSizeMode.scale,
      hideUnneededScrollbars: true,
      onLoaded: !highlightFirstRow || rows.isEmpty
          ? null
          : (event) {
              final first = event.stateManager.refRows.first;
              event.stateManager.setCurrentCell(first.cells['loginId'], 0);
            },
      onSelected: (event) {
        final TrinaRow? row = event.row;
        final account = row == null ? null : accountsByRow[row];
        if (account != null) onSelected(account);
      },
    );
  }
}
