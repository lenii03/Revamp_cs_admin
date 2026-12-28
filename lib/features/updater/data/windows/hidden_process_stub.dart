import 'dart:io';

int startHiddenCmdScript(String scriptPath, {required String workingDir}) =>
    throw UnsupportedError('Windows only');

Never terminateCurrentProcessImmediately(int exitCode) => exit(exitCode);
