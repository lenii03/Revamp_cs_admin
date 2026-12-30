import 'dart:io';

import 'package:el_csadmin/app_config/app_config.dart';
import 'package:el_csadmin/core/config/app_update_config.dart';
import 'package:el_csadmin/core/network/server_config.dart';
import 'package:el_csadmin/core/window_manager/windows_manage_helper.dart';
import 'package:flutter/foundation.dart';
import 'package:el_csadmin/features/updater/data/appcast_client_impl.dart';
import 'package:el_csadmin/features/updater/data/update_preferences_impl.dart';
import 'package:el_csadmin/features/updater/data/windows/windows_signature_verifier.dart';
import 'package:el_csadmin/features/updater/data/windows/windows_update_installer.dart';
import 'package:el_csadmin/features/updater/domain/entities/app_version.dart';
import 'package:el_csadmin/features/updater/domain/repositories/appcast_client.dart';
import 'package:el_csadmin/features/updater/domain/repositories/update_preferences.dart';
import 'package:el_csadmin/features/updater/domain/services/update_installer.dart';
import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:el_csadmin/features/cs/cs_logs/presentation/bloc/cs_logs_bloc.dart';
import 'package:el_csadmin/features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import 'package:el_csadmin/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:el_csadmin/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:el_csadmin/features/dashboard/domain/usecases/get_dashboard_metrics_usecase.dart';
import 'package:el_csadmin/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_bloc.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_linked_accounts_cubit.dart';
import 'package:el_csadmin/features/online/approval/data/datasources/approval_remote_data_source.dart';
import 'package:el_csadmin/features/online/approval/data/repositories/approval_repository_impl.dart';
import 'package:el_csadmin/features/online/approval/domain/repositories/approval_repository.dart';
import 'package:el_csadmin/features/online/approval/domain/usecases/approval_usecases.dart';
import 'package:el_csadmin/features/online/online_id/data/repositories/online_id_repository_impl.dart';
import 'package:el_csadmin/features/online/online_id/data/datasources/online_id_local_data_source.dart';
import 'package:el_csadmin/features/online/online_id/data/datasources/online_id_remote_data_source.dart';
import 'package:el_csadmin/features/online/online_id/domain/repositories/online_id_repository.dart';
import 'package:el_csadmin/features/online/online_id/domain/usecases/online_id_usecases.dart';
import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_bloc.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/presentation/bloc/approve_opening_bloc.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/presentation/bloc/opening_account_picker_cubit.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/data/datasources/approve_opening_remote_data_source.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/data/repositories/approve_opening_repository_impl.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/domain/repositories/approve_opening_repository.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/domain/usecases/approve_opening_usecases.dart';
import 'package:el_csadmin/features/user_communication/notification/presentation/bloc/notification_bloc.dart';
import 'package:el_csadmin/features/user_communication/notification/data/datasources/notification_remote_data_source.dart';
import 'package:el_csadmin/features/user_communication/notification/data/repositories/notification_repository_impl.dart';
import 'package:el_csadmin/features/user_communication/notification/domain/repositories/notification_repository.dart';
import 'package:el_csadmin/features/user_communication/notification/domain/usecases/notification_usecases.dart';
import 'package:el_csadmin/features/user_communication/send_email/presentation/bloc/send_email_bloc.dart';
import 'package:el_csadmin/features/user_communication/send_email/data/repositories/send_email_queue_repository.dart';
import 'package:el_csadmin/features/user_communication/send_email/data/datasources/send_email_remote_data_source.dart';
import 'package:el_csadmin/features/user_communication/send_email/domain/repositories/send_email_repository.dart';
import 'package:el_csadmin/features/user_communication/send_email/domain/usecases/send_email_usecases.dart';
import 'package:get_it/get_it.dart';
import 'data/local/app_preferences_store.dart';
import 'data/local/auth_session_store.dart';
import 'data/local/legacy_storage_migrator.dart';
import 'data/remote/dio_client.dart';
import 'data/repositories/login_repository.dart';
import 'features/authentication/domain/repositories/auth_repository.dart';
import 'features/authentication/domain/repositories/auth_repository_impl.dart';
import 'features/authentication/presentation/bloc/authentication_bloc.dart';
import 'features/cs/manage_cs/data/datasources/manage_cs_local_data_source.dart';
import 'features/cs/manage_cs/data/datasources/manage_cs_remote_data_source.dart';
import 'features/cs/manage_cs/data/repositories/manage_cs_repository_impl.dart';
import 'features/cs/manage_cs/domain/repositories/manage_cs_repository.dart';
import 'features/cs/manage_cs/domain/usecases/manage_cs_usecases.dart';
import 'features/cs/manage_cs/presentation/bloc/manage_cs_bloc.dart';
import 'features/cs/cs_logs/data/datasources/cs_logs_remote_data_source.dart';
import 'features/cs/cs_logs/data/repositories/cs_logs_repository_impl.dart';
import 'features/cs/cs_logs/domain/repositories/cs_logs_repository.dart';
import 'features/cs/cs_logs/domain/usecases/get_cs_logs_usecase.dart';
import 'shared/features/api_datafeed/data/datasources/api_datafeed_network_data_source.dart';
import 'shared/features/api_datafeed/domain/repositories/api_datafeed_repository.dart';
import 'shared/features/api_datafeed/domain/repositories/api_datafeed_repository_impl.dart';

final locator = GetIt.instance;
Future<void> setupLocator() async {
  final preferencesStore = AppPreferencesStore();
  await preferencesStore.init();
  locator.registerSingleton<AppPreferencesStore>(preferencesStore);

  final authSessionStore = AuthSessionStore();
  await authSessionStore.init();
  locator.registerSingleton<AuthSessionStore>(authSessionStore);

  await LegacyStorageMigrator.migrateIfNeeded(
    preferencesStore: preferencesStore,
    authStore: authSessionStore,
  );
  final dioClient = DioClient();
  await dioClient.init();
  locator.registerSingleton<DioClient>(dioClient);
  locator.registerLazySingleton<ManageCsRemoteDataSourceImpl>(
    () => ManageCsRemoteDataSourceImpl(locator<DioClient>()),
  );
  locator.registerLazySingleton<CsLogsRemoteDataSourceImpl>(
    () => CsLogsRemoteDataSourceImpl(locator<DioClient>()),
  );
  locator.registerLazySingleton<OnlineIdRemoteDataSourceImpl>(
    () => OnlineIdRemoteDataSourceImpl(locator<DioClient>()),
  );
  locator.registerLazySingleton<ApprovalRemoteDataSourceImpl>(
    () => ApprovalRemoteDataSourceImpl(locator<DioClient>()),
  );
  locator.registerLazySingleton<ApproveOpeningRemoteDataSourceImpl>(
    () => ApproveOpeningRemoteDataSourceImpl(locator<DioClient>()),
  );
  locator.registerLazySingleton<NotificationRemoteDataSourceImpl>(
    () => NotificationRemoteDataSourceImpl(locator<DioClient>()),
  );
  locator.registerLazySingleton<DashboardRemoteDataSourceImpl>(
    () => DashboardRemoteDataSourceImpl(locator<DioClient>()),
  );

  locator.registerLazySingleton<ApiDatafeedNetworkDataSource>(
    () => ApiDatafeedNetworkDataSourceImpl(
      locator<DioClient>(),
      locator<AuthSessionStore>(),
    ),
  );
  locator.registerLazySingleton<ApiDatafeedNetworkDataSourceMockImpl>(
    () => const ApiDatafeedNetworkDataSourceMockImpl(),
  );
  locator.registerLazySingleton<ApiDatafeedRepository>(
    () => ApiDatafeedRepositoryImpl(locator<ApiDatafeedNetworkDataSource>()),
  );

  locator.registerLazySingleton<LoginRepository>(() => LoginRepository());
  locator.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      loginRepository: locator<LoginRepository>(),
      authSessionStore: locator<AuthSessionStore>(),
    ),
  );

  locator.registerFactory<AuthenticationBloc>(
    () => AuthenticationBloc(authRepository: locator<AuthRepository>()),
  );
  locator.registerLazySingleton<DashboardRemoteDataSource>(
    () => locator<DashboardRemoteDataSourceImpl>(),
  );
  locator.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(locator<DashboardRemoteDataSource>()),
  );
  locator.registerLazySingleton(
    () => GetDashboardMetricsUseCase(locator<DashboardRepository>()),
  );
  locator.registerFactory<DashboardBloc>(
    () => DashboardBloc(getMetrics: locator<GetDashboardMetricsUseCase>()),
  );
  locator.registerLazySingleton<SendEmailRemoteDataSource>(
    () => SendEmailRemoteDataSourceImpl(locator<DioClient>()),
  );
  locator.registerLazySingleton<SendEmailRepository>(
    () => SendEmailQueueRepository(
      locator<AppPreferencesStore>(),
      locator<AuthSessionStore>(),
      remoteDataSource: locator<SendEmailRemoteDataSource>(),
    ),
  );

  locator.registerLazySingleton<ManageCsRemoteDataSource>(
    () => locator<ManageCsRemoteDataSourceImpl>(),
  );
  locator.registerLazySingleton<ManageCsLocalDataSource>(
    () => ManageCsLocalDataSourceImpl(locator<AuthSessionStore>()),
  );
  locator.registerLazySingleton<ManageCsRepository>(
    () => ManageCsRepositoryImpl(
      locator<ManageCsRemoteDataSource>(),
      locator<ManageCsLocalDataSource>(),
    ),
  );
  locator.registerLazySingleton(
    () => GetManageCsUsersUseCase(locator<ManageCsRepository>()),
  );
  locator.registerLazySingleton(
    () => GetCsUserSuggestionsUseCase(locator<ManageCsRepository>()),
  );
  locator.registerLazySingleton(
    () => AddManageCsUserUseCase(locator<ManageCsRepository>()),
  );
  locator.registerLazySingleton(
    () => EditManageCsUserUseCase(locator<ManageCsRepository>()),
  );
  locator.registerLazySingleton(
    () => DeleteManageCsUserUseCase(locator<ManageCsRepository>()),
  );
  locator.registerLazySingleton(
    () => ResetManageCsPasswordUseCase(locator<ManageCsRepository>()),
  );
  locator.registerFactory<ManageCsBloc>(
    () => ManageCsBloc(
      getUsers: locator<GetManageCsUsersUseCase>(),
      getSuggestions: locator<GetCsUserSuggestionsUseCase>(),
      addUser: locator<AddManageCsUserUseCase>(),
      editUser: locator<EditManageCsUserUseCase>(),
      deleteUser: locator<DeleteManageCsUserUseCase>(),
      resetPassword: locator<ResetManageCsPasswordUseCase>(),
    ),
  );

  locator.registerLazySingleton<CsLogsRemoteDataSource>(
    () => locator<CsLogsRemoteDataSourceImpl>(),
  );
  locator.registerLazySingleton<CsLogsRepository>(
    () => CsLogsRepositoryImpl(locator<CsLogsRemoteDataSource>()),
  );
  locator.registerLazySingleton(
    () => GetCsLogsUseCase(locator<CsLogsRepository>()),
  );
  locator.registerLazySingleton(
    () => GetCsLoginSuggestionsUseCase(locator<CsLogsRepository>()),
  );
  locator.registerFactory<CsLogsBloc>(
    () => CsLogsBloc(
      getLogs: locator<GetCsLogsUseCase>(),
      getSuggestions: locator<GetCsLoginSuggestionsUseCase>(),
    ),
  );

  locator.registerLazySingleton<OnlineIdRepository>(
    () => OnlineIdRepositoryImpl(
      locator<OnlineIdRemoteDataSource>(),
      locator<OnlineIdLocalDataSource>(),
    ),
  );
  locator.registerLazySingleton<OnlineIdLocalDataSource>(
    () => OnlineIdLocalDataSourceImpl(locator<AuthSessionStore>()),
  );
  locator.registerLazySingleton<OnlineIdRemoteDataSource>(
    () => locator<OnlineIdRemoteDataSourceImpl>(),
  );
  locator.registerLazySingleton(
    () => GetOnlineIdsUseCase(locator<OnlineIdRepository>()),
  );
  locator.registerLazySingleton(
    () => SaveOnlineIdUseCase(locator<OnlineIdRepository>()),
  );
  locator.registerLazySingleton(
    () => SaveOnlineUserUseCase(locator<OnlineIdRepository>()),
  );
  locator.registerLazySingleton(
    () => DeleteOnlineUserUseCase(locator<OnlineIdRepository>()),
  );
  locator.registerLazySingleton(
    () => ResetOnlineIdUseCase(locator<OnlineIdRepository>()),
  );
  locator.registerLazySingleton(
    () => UpdateOnlineUserStatusUseCase(locator<OnlineIdRepository>()),
  );
  locator.registerLazySingleton(
    () => SendOnlineUserOpeningEmailUseCase(locator<OnlineIdRepository>()),
  );

  locator.registerLazySingleton(
    () => GetOnlineUserSuggestionsUseCase(locator<OnlineIdRepository>()),
  );
  locator.registerFactory<OnlineIdBloc>(
    () => OnlineIdBloc(
      getOnlineIds: locator<GetOnlineIdsUseCase>(),
      getSuggestions: locator<GetOnlineUserSuggestionsUseCase>(),
      saveOnlineId: locator<SaveOnlineIdUseCase>(),
      saveOnlineUser: locator<SaveOnlineUserUseCase>(),
      deleteOnlineUser: locator<DeleteOnlineUserUseCase>(),
      resetOnlineId: locator<ResetOnlineIdUseCase>(),
      updateStatus: locator<UpdateOnlineUserStatusUseCase>(),
      sendOpeningEmail: locator<SendOnlineUserOpeningEmailUseCase>(),
      authSessionStore: locator<AuthSessionStore>(),
      queueRepository: locator<SendEmailRepository>(),
    ),
  );
  locator.registerLazySingleton<ApprovalRemoteDataSource>(
    () => locator<ApprovalRemoteDataSourceImpl>(),
  );
  locator.registerLazySingleton<ApprovalRepository>(
    () => ApprovalRepositoryImpl(
      locator<ApprovalRemoteDataSource>(),
      locator<AuthSessionStore>(),
    ),
  );
  locator.registerLazySingleton(
    () => GetApprovalsUseCase(locator<ApprovalRepository>()),
  );
  locator.registerLazySingleton(
    () => GetApprovalSuggestionsUseCase(locator<ApprovalRepository>()),
  );
  locator.registerLazySingleton(
    () => UpdateApprovalStatusUseCase(locator<ApprovalRepository>()),
  );
  locator.registerLazySingleton(
    () => GetApprovalLinkedAccountsUseCase(locator<ApprovalRepository>()),
  );
  locator.registerLazySingleton(
    () => GetApprovalNewLinkedAccountsUseCase(locator<ApprovalRepository>()),
  );
  locator.registerFactory<ApprovalScreenBloc>(
    () => ApprovalScreenBloc(
      getApprovals: locator<GetApprovalsUseCase>(),
      getSuggestions: locator<GetApprovalSuggestionsUseCase>(),
      updateApprovalStatus: locator<UpdateApprovalStatusUseCase>(),
    ),
  );
  locator.registerFactory<ApprovalLinkedAccountsCubit>(
    () => ApprovalLinkedAccountsCubit(
      getLinkedAccounts: locator<GetApprovalLinkedAccountsUseCase>(),
      getNewLinkedAccounts: locator<GetApprovalNewLinkedAccountsUseCase>(),
    ),
  );
  locator.registerFactory(
    () => SendEmailForgotBloc(
      getRequests: GetForgotEmailRequestsUseCase(
        locator<SendEmailRepository>(),
      ),
      clearPending: ClearPendingForgotEmailsUseCase(
        locator<SendEmailRepository>(),
      ),
      sendEmail: SendForgotEmailUseCase(locator<SendEmailRepository>()),
    ),
  );
  locator.registerLazySingleton<ApproveOpeningRemoteDataSource>(
    () => locator<ApproveOpeningRemoteDataSourceImpl>(),
  );
  locator.registerLazySingleton<ApproveOpeningRepository>(
    () => ApproveOpeningRepositoryImpl(
      locator<ApproveOpeningRemoteDataSource>(),
      locator<AuthSessionStore>(),
    ),
  );
  locator.registerLazySingleton(
    () => GetOpeningAccountsUseCase(locator<ApproveOpeningRepository>()),
  );
  locator.registerLazySingleton(
    () => GetOpeningAccountSuggestionsUseCase(
      locator<ApproveOpeningRepository>(),
    ),
  );
  locator.registerLazySingleton(
    () => SendOpeningAccountEmailUseCase(locator<ApproveOpeningRepository>()),
  );
  locator.registerFactory<ApproveOpeningBloc>(
    () => ApproveOpeningBloc(
      sendEmail: locator<SendOpeningAccountEmailUseCase>(),
    ),
  );
  locator.registerFactory<OpeningAccountPickerCubit>(
    () => OpeningAccountPickerCubit(
      getAccounts: locator<GetOpeningAccountsUseCase>(),
      getSuggestions: locator<GetOpeningAccountSuggestionsUseCase>(),
    ),
  );
  locator.registerLazySingleton<NotificationRemoteDataSource>(
    () => locator<NotificationRemoteDataSourceImpl>(),
  );
  locator.registerLazySingleton<NotificationRepository>(
    () => NotificationRepositoryImpl(locator<NotificationRemoteDataSource>()),
  );
  locator.registerLazySingleton(
    () => GetSchedulersUseCase(locator<NotificationRepository>()),
  );
  locator.registerLazySingleton(
    () => CreateSchedulerUseCase(locator<NotificationRepository>()),
  );
  locator.registerFactory<NotificationBloc>(
    () => NotificationBloc(
      getSchedulers: locator<GetSchedulersUseCase>(),
      createScheduler: locator<CreateSchedulerUseCase>(),
    ),
  );
  await _setupUpdater();
}

/// Auto update through appcast.xml at APPCAST_URL (like the OLT app). Off
/// when APPCAST_URL is empty (dev builds) or the update public key is
/// missing.
Future<void> _setupUpdater() async {
  const envConfig = AppUpdateConfig.fromEnvironment();
  final hasEnvOverride = envConfig.isEnabled;
  final config = AppUpdateConfig.resolved();

  final allowedInMode = !kDebugMode || AppConfig.enableAppUpdateInDebug;
  final updaterEnabled =
      hasEnvOverride || (AppConfig.useAppUpdate && allowedInMode);

  UpdateInstaller? installer;
  if (updaterEnabled && Platform.isWindows) {
    final baseDir = WindowsUpdateInstaller.defaultBaseDir();
    final verifier = await WindowsSignatureVerifier.load();
    if (verifier != null) {
      installer = WindowsUpdateInstaller(verifier: verifier, baseDir: baseDir);
    }
  }

  locator.registerLazySingleton<AppcastClient>(() => AppcastClientImpl());
  locator.registerLazySingleton<UpdatePreferences>(
    () => UpdatePreferencesImpl(locator<AppPreferencesStore>()),
  );
  if (installer != null) {
    locator.registerSingleton<UpdateInstaller>(installer);
  }

  var current = AppVersion([0, 0, 0]);
  try {
    final info = await PackageInfo.fromPlatform();
    current =
        AppVersion.tryParse('${info.version}+${info.buildNumber}') ??
        AppVersion.tryParse(info.version) ??
        current;
  } catch (_) {}

  final Uri? initialFeed;
  if (installer == null) {
    initialFeed = null;
  } else if (hasEnvOverride) {
    initialFeed = envConfig.feedUri;
  } else {
    initialFeed = await ServerConfig.getAppcastUri() ?? config.feedUri;
  }

  locator.registerSingleton<UpdateCubit>(
    UpdateCubit(
      feed: initialFeed,
      fallbackFeed: config.feedUri,
      client: locator<AppcastClient>(),
      preferences: locator<UpdatePreferences>(),
      installer: installer,
      currentVersion: current,
      quitApp: () async {
        // Same as closing CS Admin: the in-memory session password is cleared.
        locator<AuthSessionStore>().clearActivePassword();
        if (Platform.isWindows) {
          WindowsUpdateInstaller.terminateApp();
        }
        await WindowsManageHelper.closeApp();
      },
      initialDelay: config.initialDelay,
      checkInterval: config.checkInterval,
      remindAfter: config.remindAfter,
    ),
  );
}
