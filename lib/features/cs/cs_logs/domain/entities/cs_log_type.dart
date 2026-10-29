/// Log type names, in API order (index = `LogType`), same text as the old app.
class CsLogType {
  CsLogType._();

  static const showAll = -1;

  static const names = [
    'CS Login Failed',
    'CS Succeeded Login',
    'CS Logout',
    'Create New CS Id',
    'Edit CS Id',
    'Delete CS Id',
    'Create New Online Id',
    'Edit Online Id',
    'Delete Online Id',
    'Approve Online Id',
    'Reject Online Id',
    'Reset PIN',
    'Reset Password',
    'Reset PIN dan Password',
    'Sent Email Persetujuan Pembukaan Rekening',
    'Link Account',
    'Approve Link Account',
    'Send Online User Disclaimer',
    'Send Email Customer Ratio',
    'Approve Unlink Account',
    'Unlink Account',
    'Send Email Opening Account',
    'Send Email Forget PIN and Password',
  ];

  static String description(int logType) =>
      logType >= 0 && logType < names.length
      ? names[logType]
      : 'x-Unknown Action';
}
