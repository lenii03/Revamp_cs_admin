import 'package:dio/dio.dart';
import 'package:el_csadmin/features/updater/data/appcast/appcast_format.dart';
import 'package:el_csadmin/features/updater/domain/entities/appcast_release.dart';
import 'package:el_csadmin/features/updater/domain/repositories/appcast_client.dart';

class AppcastClientImpl implements AppcastClient {
  final Dio _dio;

  AppcastClientImpl({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              responseType: ResponseType.plain,
              headers: const {'Cache-Control': 'no-cache'},
            ),
          );

  @override
  Future<List<AppcastRelease>> releases(Uri feed, String platform) async {
    final response = await _dio.getUri<String>(feed);
    final body = response.data ?? '';
    return AppcastDocument.parse(
      body,
    ).history(platform: platform, feedUrl: feed);
  }
}
