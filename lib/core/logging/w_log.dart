import 'dart:io';

import 'package:flutter/foundation.dart';

/// Writes csLog.csv in the same format as the old CS Admin. The file is
/// replaced on every app start and keeps the latest [_maxLogs] rows.
///
/// Does nothing until [config] is called, so tests never touch the disk.
class WLog {
  WLog._();

  static final List<String> _logData = [];
  static String _delimiter = ',';
  static bool _showDebugPrint = false;
  static int _maxLogs = 1000;
  static List<String> _debugPrintExcludeFilter = [];
  static File? _file;
  static Future<void> _pendingWrite = Future.value();

  static void config({
    required String logPath,
    String delimiter = ',',
    bool showDebugPrint = false,
    int maxLogs = 1000,
    List<String> debugPrintExcludeFilter = const [],
  }) {
    _delimiter = delimiter;
    _showDebugPrint = showDebugPrint;
    _maxLogs = maxLogs;
    _debugPrintExcludeFilter = debugPrintExcludeFilter;
    _logData.clear();
    _file = File(logPath);
  }

  static void info({
    required String name,
    String description = '',
    bool debugPrint = true,
  }) => _write(name, description, 'INFO', debugPrint);

  static void error({
    required String name,
    String description = '',
    bool debugPrint = true,
  }) => _write(name, description, 'ERROR', debugPrint);

  static void success({
    required String name,
    String description = '',
    bool debugPrint = true,
  }) => _write(name, description, 'SUCCESS', debugPrint);

  /// Logs a button press under its old CS Admin id.
  static void click(String id) =>
      info(name: LogId.buttonPress, description: 'Click :: $id');

  /// Wraps [action] so that pressing it logs [id] first. A null [action] stays
  /// null, which keeps a disabled button disabled.
  static VoidCallback? logged(String id, VoidCallback? action) {
    if (action == null) return null;
    return () {
      click(id);
      action();
    };
  }

  /// Waits until every row logged so far reached the disk.
  static Future<void> flush() => _pendingWrite;

  static void _write(
    String name,
    String description,
    String status,
    bool showInConsole,
  ) {
    final file = _file;
    if (file == null) return;

    if (kDebugMode && _showDebugPrint && showInConsole) {
      final line = '[$status] $name - $description';
      if (!_debugPrintExcludeFilter.any(line.contains)) {
        debugPrint(line);
      }
    }

    final cleared = description
        .replaceAll(_delimiter, 'ˏ ')
        .replaceAll('\n', 'ˏ ');
    if (_logData.isEmpty) _logData.add('Name,Status,Time,Description');
    if (_logData.length > _maxLogs) _logData.removeAt(1);
    _logData.add(
      [
        name,
        status,
        DateTime.now().toIso8601String(),
        cleared,
      ].join(_delimiter),
    );

    final content = _logData.join('\n');
    _pendingWrite = _pendingWrite.then((_) async {
      try {
        await file.writeAsString(content);
      } on FileSystemException {
        // The file may be open in Excel. The next row rewrites all of it.
      }
    });
  }
}

/// Log names and ids from the old CS Admin, kept so csLog.csv reads the same.
abstract final class LogId {
  static const dio = 'Dio::Api';
  static const switchPage = 'GetX::SwitchPage';
  static const buttonPress = 'ButtonAction';
  static const mdi = 'Mdi::Windows';
  static const exception = 'Exception';
  static const checkChecksum = 'checkChecksum';
  static const checkAndUpdate = 'checkAndUpdate';
  static const setIp = 'LOGIN::Set IP';

  static const mdiManageCsAddEdit = 'ID.ManageCSUser.Mdi.AddEditCsDialog';
  static const mdiApproval = 'ID.ApprovalScreen.Mdi.AddEditCsDialog';
  static const mdiOpeningAddAccount =
      'ID.ApproveOpeningAccounts.Mdi.AddAccountDialog';
  static const mdiOnlineAddEdit =
      'ID.CreateOnlineId.Mdi.AddEditOnlineUserDialog';
  static const mdiOnlineUpdateStatus =
      'ID.CreateOnlineId.Mdi.UpdateStatusDialog';
  static const mdiOnlineLinkAccount = 'ID.CreateOnlineId.Mdi.LinkAccountDialog';
  static const mdiOnlineResetPwdOrPin = 'ID.CreateOnlineId.Mdi.ResetPWDOrPIN';
  static const mdiOnlineListNewLink =
      'ID.CreateOnlineId.Mdi.ListNewLinkAccountDialog';
  static const mdiOnlinePrint = 'ID.CreateOnlineId.Mdi.PDFWantPrint';
  static const mdiOnlinePreview = 'ID.CreateOnlineId.Mdi.PreviewPDFOnlineUser';

  static const btnLogin = 'ID.Login.Btn.Login';
  static const btnLoginConfig = 'ID.Login.Btn.Config';
  static const btnLoginConfirmConfig = 'ID.Login.Btn.Confirm.Config';
  static const btnLoginResetConfig = 'ID.Login.Btn.Reset.Config';

  static const btnCsAdd = 'ID.ManageCSUser.Btn.AddNewUser';
  static const btnCsEdit = 'ID.ManageCSUser.Btn.EditUser';
  static const btnCsDelete = 'ID.ManageCSUser.Btn.DeleteUser';
  static const btnCsResetPassword = 'ID.ManageCSUser.Btn.ResetPassword';
  static const btnCsCloseDialog = 'ID.ManageCSUser.Btn.CloseDialog';
  static const btnCsSaveDialog = 'ID.ManageCSUser.Btn.SaveDialog';

  static const btnApprovalCancel =
      'ID.ApprovalScreen.Btn.ApprovalDialog.Cancel';
  static const btnApprovalApprove =
      'ID.ApprovalScreen.Btn.ApprovalDialog.Approve';
  static const btnApprovalReject =
      'ID.ApprovalScreen.Btn.ApprovalDialog.Reject';

  static const btnOpeningAdd = 'ID.ApproveOpeningAccounts.Btn.Add';
  static const btnOpeningRemove = 'ID.ApproveOpeningAccounts.Btn.Remove';
  static const btnOpeningClear = 'ID.ApproveOpeningAccounts.Btn.Clear';
  static const btnOpeningDialogClose =
      'ID.ApproveOpeningAccounts.Btn.AddAccountDialog.Close';
  static const btnOpeningDialogAdd =
      'ID.ApproveOpeningAccounts.Btn.AddAccountDialog.Add';

  static const btnOnlineAdd = 'ID.CreateOnlineId.Btn.AddUser';
  static const btnOnlineEdit = 'ID.CreateOnlineId.Btn.EditUser';
  static const btnOnlineDelete = 'ID.CreateOnlineId.Btn.DeleteUser';
  static const btnOnlineResetPassword = 'ID.CreateOnlineId.Btn.ResetPassword';
  static const btnOnlineResetPin = 'ID.CreateOnlineId.Btn.ResetPIN';
  static const btnOnlineLinkAccount = 'ID.CreateOnlineId.Btn.LinkAccount';
  static const btnOnlineDropDownUpdateStatus =
      'ID.CreateOnlineId.Btn.DropDown.UpdateStatus';
  static const btnOnlineDropDownSendEmail =
      'ID.CreateOnlineId.Btn.DropDown.PembukaanRekening';
  static const btnOnlineFormClose =
      'ID.CreateOnlineId.Btn.AddEditOnlineUserDialog.Close';
  static const btnOnlineFormSubmit =
      'ID.CreateOnlineId.Btn.AddEditOnlineUserDialog.Submit';
  static const btnOnlineFormUnlink =
      'ID.CreateOnlineId.Btn.AddEditOnlineUserDialog.Unlink';
  static const btnOnlineFormResetUnlink =
      'ID.CreateOnlineId.Btn.AddEditOnlineUserDialog.ResetUnlink';
  static const btnOnlineFormRemoveAccount =
      'ID.CreateOnlineId.Btn.AddEditOnlineUserDialog.RemoveAccount';
  static const btnOnlinePrintClose = 'ID.CreateOnlineId.Btn.PDFWantPrint.Close';
  static const btnOnlinePrintSubmit =
      'ID.CreateOnlineId.Btn.PDFWantPrint.submit';
  static const btnOnlineStatusCancel =
      'ID.CreateOnlineId.Btn.UpdateStatusDialog.Cancel';
  static const btnOnlineStatusUpdate =
      'ID.CreateOnlineId.Btn.UpdateStatusDialog.Update';
  static const btnOnlineResetClose =
      'ID.CreateOnlineId.Btn.ResetPWDOrPIN.Close';
  static const btnOnlineResetSubmit =
      'ID.CreateOnlineId.Btn.ResetPWDOrPIN.Submit';
  static const btnLinkCancel = 'ID.CreateOnlineId.Btn.LinkAccountDialog.Cancel';
  static const btnLinkList =
      'ID.CreateOnlineId.Btn.LinkAccountDialog.ListLinkAccount';
  static const btnLinkLink =
      'ID.CreateOnlineId.Btn.LinkAccountDialog.LinkAccount';
  static const btnLinkUnlink =
      'ID.CreateOnlineId.Btn.LinkAccountDialog.UnlinkAccount';
  static const btnLinkReset = 'ID.CreateOnlineId.Btn.LinkAccountDialog.Reset';
  static const btnLinkSave = 'ID.CreateOnlineId.Btn.LinkAccountDialog.Save';
}
