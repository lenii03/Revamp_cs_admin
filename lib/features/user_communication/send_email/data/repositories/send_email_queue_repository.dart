import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/data/local/app_preferences_store.dart';
import 'package:el_csadmin/data/local/auth_session_store.dart';
import 'package:el_csadmin/data/local/legacy_storage_migrator.dart';
import 'package:el_csadmin/features/user_communication/send_email/data/datasources/send_email_remote_data_source.dart';
import 'package:el_csadmin/features/user_communication/send_email/data/models/send_email_forgot_model.dart';
import 'package:el_csadmin/features/user_communication/send_email/domain/entities/forgot_email_request.dart';
import 'package:el_csadmin/features/user_communication/send_email/domain/repositories/send_email_repository.dart';
import 'package:encrypt/encrypt.dart';

class SendEmailQueueRepository implements SendEmailRepository {
  SendEmailQueueRepository(
    this._preferencesStore,
    this._authSessionStore, {
    SendEmailRemoteDataSource? remoteDataSource,
    String? userProfile,
  }) : _remoteDataSource = remoteDataSource,
       _userProfile = userProfile ?? Platform.environment['USERPROFILE'];

  final AppPreferencesStore _preferencesStore;
  final AuthSessionStore _authSessionStore;
  final SendEmailRemoteDataSource? _remoteDataSource;
  final String? _userProfile;
  final List<SendEmailForgotModel> _items = [];
  Future<void> _operationQueue = Future.value();

  @override
  Future<Either<String, List<ForgotEmailRequest>>> fetchRequests() =>
      _guard(_requests);

  @override
  Future<Either<String, Unit>> enqueue(ForgotEmailRequest request) => _guard(
    () => _runExclusive(() async {
      await _load();
      final item = SendEmailForgotModel.fromEntity(request);
      _items.insert(0, item);
      await _persist();
      await _writeToLegacyQueue(item);
      return unit;
    }),
    logName: 'addSendEmailForgotPasswordData',
  );

  @override
  Future<Either<String, Unit>> markEmailSent(String requestKey) => _guard(
    () => _runExclusive(() async {
      await _markSent(requestKey);
      return unit;
    }),
    logName: 'updateSendEmailForgotPasswordData',
  );

  @override
  Future<Either<String, List<ForgotEmailRequest>>> clearPending() => _guard(
    () => _runExclusive(() async {
      await _load();
      _items.removeWhere((item) => item.status == 1);
      await _removePendingFromLegacyQueues();
      await _persist();
      return _requests();
    }),
  );

  @override
  Future<Either<String, List<ForgotEmailRequest>>> sendEmail(
    ForgotEmailRequest request,
  ) async {
    final csLoginId = _authSessionStore.loginId;
    if (csLoginId.isEmpty) {
      return const Left(
        'The active CS Login ID was not found. Please log in again.',
      );
    }
    return _guard(() async {
      await _remoteDataSource!.sendForgotEmail(
        loginId: request.loginId,
        actionType: request.actionType,
        csLoginId: csLoginId,
      );
      return _runExclusive(() async {
        await _markSent(request.key);
        return _requests();
      });
    });
  }

  Future<List<ForgotEmailRequest>> _requests() async {
    await _load();
    return _items.map((item) => item.toEntity()).toList();
  }

  Future<void> _markSent(String requestKey) async {
    await _load();
    final index = _items.indexWhere((item) => item.key == requestKey);
    if (index < 0) {
      throw StateError(
        'Send Email request $requestKey was not found in the local queue.',
      );
    }
    _items[index]
      ..status = 2
      ..sendDate = DateTime.now().millisecondsSinceEpoch;
    await _persist();
    await _writeToLegacyQueue(_items[index]);
  }

  Future<Either<String, T>> _guard<T>(
    Future<T> Function() run, {
    String? logName,
  }) async {
    try {
      return Right(await run());
    } catch (error) {
      if (logName != null) WLog.error(name: logName, description: '$error');
      return Left(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<List<SendEmailForgotModel>> _load() async {
    final raw = _preferencesStore.forgotEmailQueueRaw;
    if (raw.isEmpty) {
      _items.clear();
    } else {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('Invalid Send Email queue format.');
      }

      final rawList = decoded['ListEmailForgotPINAndPassword'];
      _items
        ..clear()
        ..addAll(
          rawList is List
              ? rawList.whereType<Map>().map(
                  (item) => SendEmailForgotModel.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
              : const [],
        );
    }

    await _synchronizeLegacyQueue();
    _items.sort((a, b) => b.createDate.compareTo(a.createDate));
    return List.unmodifiable(_items);
  }

  Future<void> _persist() {
    return _preferencesStore.setForgotEmailQueueRaw(
      jsonEncode({
        'ListEmailForgotPINAndPassword': _items
            .map((item) => item.toJson())
            .toList(),
      }),
    );
  }

  Future<T> _runExclusive<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _operationQueue = _operationQueue.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> _synchronizeLegacyQueue() async {
    final legacyItems = await _readLegacyQueue();
    if (legacyItems.isEmpty) return;

    final newApplicationItems = _items
        .where((item) => item.source == 'new')
        .toList();
    final newItemsByRequestId = {
      for (final item in newApplicationItems)
        if (item.requestId.isNotEmpty) item.requestId: item,
    };
    // Rows saved before ids were kept can only be matched by user and action.
    final currentByKey = <String, List<SendEmailForgotModel>>{};
    final currentWithoutId = <String, List<SendEmailForgotModel>>{};
    for (final item in _items.where((item) => item.source != 'new')) {
      (item.id == 0 ? currentWithoutId : currentByKey)
          .putIfAbsent(item.id == 0 ? _identity(item) : item.key, () => [])
          .add(item);
    }

    final synchronized = <SendEmailForgotModel>[];
    for (final legacyItem in legacyItems) {
      final mirroredNewItem = newItemsByRequestId[legacyItem.requestId];
      if (mirroredNewItem != null) {
        if (legacyItem.status == 2) {
          mirroredNewItem
            ..status = 2
            ..sendDate = legacyItem.sendDate;
        }
        continue;
      }

      SendEmailForgotModel? takeFrom(List<SendEmailForgotModel>? matches) =>
          matches != null && matches.isNotEmpty ? matches.removeAt(0) : null;
      final currentItem =
          takeFrom(currentByKey[legacyItem.key]) ??
          takeFrom(currentWithoutId[_identity(legacyItem)]);

      synchronized.add(
        SendEmailForgotModel(
          id: legacyItem.id,
          actionType: legacyItem.actionType,
          loginId: legacyItem.loginId,
          email: legacyItem.email,
          loginType: legacyItem.loginType,
          status: legacyItem.status == 2 || currentItem?.status == 2 ? 2 : 1,
          createDate: legacyItem.createDate,
          sendDate: legacyItem.sendDate > 0
              ? legacyItem.sendDate
              : currentItem?.sendDate ?? 0,
          requestId: currentItem?.requestId ?? legacyItem.requestId,
          source: 'legacy',
        ),
      );
    }

    for (final remainingItems in [
      ...currentByKey.values,
      ...currentWithoutId.values,
    ]) {
      synchronized.addAll(remainingItems);
    }

    _items
      ..clear()
      ..addAll(newApplicationItems)
      ..addAll(synchronized);
  }

  Future<List<SendEmailForgotModel>> _readLegacyQueue() async {
    final userProfile = _userProfile;
    if (userProfile == null || userProfile.isEmpty) return const [];

    for (final storageName in const ['Debug_CS_ADMIN', 'CS_ADMIN']) {
      final file = File('$userProfile\\Documents\\$storageName.gs');
      if (!await file.exists()) continue;

      try {
        final rawStorage =
            jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        final keyText =
            'R4PxiU3h8YoIRqVowBXm36ZcCeNeZ4s1${storageName}qVowBXm36ZcCe'
                .substring(0, 32);
        final encrypter = Encrypter(AES(Key.fromUtf8(keyText)));
        final iv = IV.fromUtf8('1234567890123456');

        String decrypt(String value) =>
            encrypter.decrypt(Encrypted.fromBase64(value), iv: iv);

        for (final entry in rawStorage.entries) {
          if (decrypt(entry.key) !=
              LegacyStorageMigrator.legacyForgotEmailQueueKey) {
            continue;
          }

          final decodedQueue = jsonDecode(decrypt(entry.value.toString()));
          if (decodedQueue is! Map) return const [];
          final rawList = decodedQueue['ListEmailForgotPINAndPassword'];
          if (rawList is! List) return const [];

          return rawList
              .whereType<Map>()
              .map(
                (item) => SendEmailForgotModel.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList();
        }
      } catch (_) {
        continue;
      }
    }
    return const [];
  }

  Future<void> _writeToLegacyQueue(SendEmailForgotModel item) async {
    final userProfile = _userProfile;
    if (userProfile == null || userProfile.isEmpty) return;

    for (final storageName in const ['Debug_CS_ADMIN', 'CS_ADMIN']) {
      final file = File('$userProfile\\Documents\\$storageName.gs');
      if (!await file.exists()) continue;

      try {
        final rawStorage =
            jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        final encrypter = _legacyEncrypter(storageName);
        final iv = IV.fromUtf8('1234567890123456');

        String decrypt(String value) =>
            encrypter.decrypt(Encrypted.fromBase64(value), iv: iv);
        String encrypt(String value) => encrypter.encrypt(value, iv: iv).base64;

        String? encryptedQueueKey;
        for (final encryptedKey in rawStorage.keys) {
          if (decrypt(encryptedKey) ==
              LegacyStorageMigrator.legacyForgotEmailQueueKey) {
            encryptedQueueKey = encryptedKey;
            break;
          }
        }

        final queue = <dynamic>[];
        if (encryptedQueueKey != null) {
          final decoded = jsonDecode(
            decrypt(rawStorage[encryptedQueueKey].toString()),
          );
          if (decoded is Map) {
            final existing = decoded['ListEmailForgotPINAndPassword'];
            if (existing is List) queue.addAll(existing);
          }
        } else {
          encryptedQueueKey = encrypt(
            LegacyStorageMigrator.legacyForgotEmailQueueKey,
          );
        }

        final legacyJson = item.toJson();
        final existingIndex = queue.indexWhere(
          (value) =>
              value is Map &&
              SendEmailForgotModel.fromJson(
                    Map<String, dynamic>.from(value),
                  ).key ==
                  item.key,
        );
        if (existingIndex >= 0) {
          queue[existingIndex] = legacyJson;
        } else {
          queue.add(legacyJson);
        }

        rawStorage[encryptedQueueKey] = encrypt(
          jsonEncode({'ListEmailForgotPINAndPassword': queue}),
        );
        await _writeFileAtomically(file, jsonEncode(rawStorage));
      } catch (error) {
        throw FileSystemException(
          'Failed to synchronize the queue with the legacy CS Admin: $error',
          file.path,
        );
      }
    }
  }

  Future<void> _removePendingFromLegacyQueues() async {
    final userProfile = _userProfile;
    if (userProfile == null || userProfile.isEmpty) return;

    for (final storageName in const ['Debug_CS_ADMIN', 'CS_ADMIN']) {
      final file = File('$userProfile\\Documents\\$storageName.gs');
      if (!await file.exists()) continue;

      try {
        final rawStorage =
            jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        final encrypter = _legacyEncrypter(storageName);
        final iv = IV.fromUtf8('1234567890123456');

        String decrypt(String value) =>
            encrypter.decrypt(Encrypted.fromBase64(value), iv: iv);
        String encrypt(String value) => encrypter.encrypt(value, iv: iv).base64;

        String? encryptedQueueKey;
        for (final encryptedKey in rawStorage.keys) {
          if (decrypt(encryptedKey) ==
              LegacyStorageMigrator.legacyForgotEmailQueueKey) {
            encryptedQueueKey = encryptedKey;
            break;
          }
        }
        if (encryptedQueueKey == null) continue;

        final decoded = jsonDecode(
          decrypt(rawStorage[encryptedQueueKey].toString()),
        );
        if (decoded is! Map) continue;

        final existingQueue = decoded['ListEmailForgotPINAndPassword'];
        if (existingQueue is! List) continue;

        final retainedQueue = existingQueue.where((value) {
          if (value is! Map) return true;
          return int.tryParse(value['status']?.toString() ?? '') != 1;
        }).toList();

        rawStorage[encryptedQueueKey] = encrypt(
          jsonEncode({'ListEmailForgotPINAndPassword': retainedQueue}),
        );
        await _writeFileAtomically(file, jsonEncode(rawStorage));
      } catch (error) {
        throw FileSystemException(
          'Failed to clear pending legacy requests: $error',
          file.path,
        );
      }
    }
  }

  Future<void> _writeFileAtomically(File target, String content) async {
    final tmp = File(
      '${target.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      await tmp.writeAsString(content, flush: true);
      await tmp.rename(target.path);
    } catch (_) {
      if (await tmp.exists()) {
        try {
          await tmp.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  Encrypter _legacyEncrypter(String storageName) {
    final keyText =
        'R4PxiU3h8YoIRqVowBXm36ZcCeNeZ4s1${storageName}qVowBXm36ZcCe'.substring(
          0,
          32,
        );
    return Encrypter(AES(Key.fromUtf8(keyText)));
  }

  String _identity(SendEmailForgotModel item) {
    return '${item.loginId.toLowerCase()}:${item.actionType}';
  }
}
