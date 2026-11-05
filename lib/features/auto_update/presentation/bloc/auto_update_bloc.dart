import 'dart:convert';

import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:flutter/foundation.dart';
import 'package:el_csadmin/features/auto_update/data/models/file_hash_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:crypto/crypto.dart';

import 'auto_update_event.dart';
import 'auto_update_state.dart';
import '../../domain/repositories/auto_update_repository.dart';

class AutoUpdateBloc extends Bloc<AutoUpdateEvent, AutoUpdateState> {
  final AutoUpdateRepository repository;
  List<Map<String, String>> localHashes = [];
  List<FileHashModel> serverHashes = [];
  List<FileHashModel> filesToUpdate = [];
  List<FileHashModel> filesToDownload = [];

  AutoUpdateBloc({required this.repository}) : super(AutoUpdateInitial()) {
    on<CheckForUpdateStarted>((event, emit) async {
      localHashes.clear();
      serverHashes.clear();
      filesToUpdate.clear();
      filesToDownload.clear();

      emit(AutoUpdateLoading("Membaca file lokal di komputer..."));
      try {
        final exePath = Platform.resolvedExecutable;
        final appDir = Directory(File(exePath).parent.path);
        final tempRoot = p.normalize(p.join(appDir.path, 'temp'));
        WLog.info(name: LogId.checkChecksum, description: appDir.path);
        final allEntities = appDir.listSync(recursive: true);

        for (final entity in allEntities) {
          if (entity is! File || p.isWithin(tempRoot, entity.path)) continue;

          final bytes = await entity.readAsBytes();
          final fileHash = md5.convert(bytes).toString();
          final relativePath = p.relative(entity.path, from: appDir.path);
          final normalizedPath = relativePath.replaceAll('\\', '/');
          localHashes.add({"fileName": normalizedPath, "fileHash": fileHash});
        }
      } catch (error) {
        emit(AutoUpdateFailure("Failed to read local files: $error"));
        return;
      }

      emit(AutoUpdateLoading("Retrieving file hashes from the update server..."));
      final result = await repository.getListHashBinaryFile();
      String? serverError;
      result.fold(
        (error) => serverError = error.toString(),
        (serverFiles) => serverHashes = serverFiles,
      );
      if (serverError != null) {
        emit(AutoUpdateFailure(serverError!));
        return;
      }

      emit(AutoUpdateLoading("Comparing local files with the server..."));
      for (final serverFile in serverHashes) {
        final localFile = localHashes.firstWhere(
          (local) =>
              local["fileName"] == _normalizeRelativePath(serverFile.fileName),
          orElse: () => {},
        );
        if (localFile.isEmpty ||
            !_hashesMatch(localFile["fileHash"] ?? '', serverFile.fileHash)) {
          filesToUpdate.add(serverFile);
        }
      }

      if (filesToUpdate.isEmpty) {
        _logFileLists();
        emit(AutoUpdateUpToDate());
        return;
      }

      emit(
        AutoUpdateLoading("Checking update files in the temporary folder..."),
      );
      try {
        WLog.info(
          name: LogId.checkChecksum,
          description: p.join(
            File(Platform.resolvedExecutable).parent.path,
            'temp',
          ),
        );
        for (final file in filesToUpdate) {
          final tempFile = File(_resolveTempPath(file.fileName));
          if (!await tempFile.exists()) {
            filesToDownload.add(file);
            continue;
          }

          final tempHash = await _calculateFileHash(tempFile);
          if (!_hashesMatch(tempHash, file.fileHash)) {
            filesToDownload.add(file);
          }
        }
      } catch (error) {
        emit(
          AutoUpdateFailure("Failed to inspect the temporary folder: $error"),
        );
        return;
      }

      _logFileLists();
      if (filesToDownload.isEmpty) {
        WLog.info(
          name: LogId.checkAndUpdate,
          description: 'Download update files finnish',
        );
        emit(AutoUpdateReadyToInstall());
      } else {
        emit(
          AutoUpdateAvailable(
            List.unmodifiable(filesToUpdate),
            List.unmodifiable(filesToDownload),
          ),
        );
      }
    });

    on<DownloadUpdateStarted>((event, emit) async {
      for (int i = 0; i < event.filesToUpdate.length; i++) {
        final file = event.filesToUpdate[i];
        late final String savePath;
        try {
          savePath = _resolveTempPath(file.fileName);
        } catch (error) {
          emit(AutoUpdateFailure(error.toString()));
          return;
        }
        final fileDir = Directory(p.dirname(savePath));
        if (!await fileDir.exists()) {
          await fileDir.create(recursive: true);
        }

        emit(AutoUpdateDownloading(i + 1, event.filesToUpdate.length, 0.0));

        final result = await repository.downloadBinaryFile(
          fileName: file.fileName,
          savePath: savePath,
          onReceiveProgress: (received, total) {
            if (total != -1) {
              final progress = received / total;
              if (!isClosed) {
                add(
                  AutoUpdateUpdateProgress(
                    i + 1,
                    event.filesToUpdate.length,
                    progress,
                  ),
                );
              }
            }
          },
        );
        if (result.isLeft()) {
          String errorMessage = 'An error occurred';
          result.fold((l) => errorMessage = l.toString(), (r) => null);

          emit(
            AutoUpdateFailure(
              'Failed to download ${file.fileName}: $errorMessage',
            ),
          );
          return;
        }

        final downloadedFile = File(savePath);
        if (!await downloadedFile.exists()) {
          emit(
            AutoUpdateFailure(
              'File ${file.fileName} was not found after download.',
            ),
          );
          return;
        }

        final downloadedHash = await _calculateFileHash(downloadedFile);
        debugPrint(
          '[AutoUpdate] File: ${file.fileName}, Expected: ${file.fileHash}, Downloaded: $downloadedHash',
        );
        if (!_hashesMatch(downloadedHash, file.fileHash)) {
          await downloadedFile.delete();
          emit(
            AutoUpdateFailure(
              'The ${file.fileName} hash does not match the server. Please try again.',
            ),
          );
          return;
        }
      }

      WLog.info(
        name: LogId.checkAndUpdate,
        description: 'Download update files finnish',
      );
      emit(AutoUpdateReadyToInstall());
    });
    on<InstallUpdateStarted>((event, emit) async {
      emit(
        AutoUpdateLoading(
          "Running the updater and restarting the application...",
        ),
      );
      try {
        final exePath = Platform.resolvedExecutable;
        final appDir = File(Platform.resolvedExecutable).parent.path;
        final appExeName = p.basename(exePath);
        final tempUpdater = File(_resolveTempPath('update.exe'));
        final installedUpdater = File(p.join(appDir, 'update.exe'));

        if (await tempUpdater.exists()) {
          try {
            await tempUpdater.copy(installedUpdater.path);
          } catch (e) {
            debugPrint(
              '[AutoUpdate] Could not copy temp updater to appDir: $e',
            );
          }
        }

        final updaterFile = await installedUpdater.exists()
            ? installedUpdater
            : tempUpdater;

        if (!await updaterFile.exists()) {
          emit(
            AutoUpdateFailure(
              'update.exe was not found. Run the update check again.',
            ),
          );
          return;
        }

        await Process.start(
          'cmd',
          ['/c', 'start', '""', updaterFile.path, '\\temp', appExeName],
          workingDirectory: appDir,
          mode: ProcessStartMode.detached,
        );
        emit(AutoUpdateSuccess());
        await Future<void>.delayed(const Duration(milliseconds: 500));
        exit(0);
      } catch (error) {
        emit(AutoUpdateFailure("Failed to run update.exe: $error"));
      }
    });
    on<AutoUpdateUpdateProgress>((event, emit) {
      emit(
        AutoUpdateDownloading(
          event.currentFileIndex,
          event.totalFiles,
          event.progress,
        ),
      );
    });
  }

  /// The file lists the old CS Admin writes to csLog.csv after comparing hashes.
  void _logFileLists() {
    void log(String label, List<Map<String, String>> files) => WLog.info(
      name: '${LogId.checkAndUpdate} :: $label',
      description: jsonEncode({'data': files}),
      debugPrint: false,
    );
    List<Map<String, String>> toJson(Iterable<FileHashModel> files) => [
      for (final file in files)
        {'fileHash': file.fileHash, 'fileName': file.fileName},
    ];

    log('Local Files', localHashes);
    log('Server Files', toJson(serverHashes));
    log(
      'Difference Files',
      toJson(filesToUpdate.where((file) => !filesToDownload.contains(file))),
    );
    log('Difference Files', toJson(filesToDownload));
  }

  String _resolveTempPath(String fileName) {
    final appDir = File(Platform.resolvedExecutable).parent.path;
    final tempRoot = p.normalize(p.join(appDir, 'temp'));
    final normalizedName = fileName.replaceAll('/', Platform.pathSeparator);
    final candidate = p.normalize(p.join(tempRoot, normalizedName));
    if (p.isAbsolute(normalizedName) ||
        (candidate != tempRoot && !p.isWithin(tempRoot, candidate))) {
      throw FormatException('Invalid update file path: $fileName');
    }
    return candidate;
  }

  String _normalizeRelativePath(String fileName) {
    return fileName.replaceAll('\\', '/');
  }

  Future<String> _calculateFileHash(File file) async {
    final bytes = await file.readAsBytes();
    return md5.convert(bytes).toString();
  }

  bool _hashesMatch(String first, String second) {
    return first.trim().toLowerCase() == second.trim().toLowerCase();
  }
}
