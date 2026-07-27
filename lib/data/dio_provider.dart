import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../providers/auth_provider.dart';
import '../config/app_config.dart'; // adjust to your actual path
import 'auth_interceptor.dart';

part 'dio_provider.g.dart';

BaseOptions _baseOptions() => BaseOptions(
  baseUrl: AppConfig.apiBaseUrl,
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 10),
  headers: {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  },
);

@riverpod
Dio dio(Ref ref) {
  final dio = Dio(_baseOptions());

  dio.interceptors.add(
    LogInterceptor(
      requestBody: AppConfig.environment == 'dev',
      responseBody: AppConfig.environment == 'dev',
    ),
  );

  final retryDio = Dio(_baseOptions());

  dio.interceptors.add(
    AuthInterceptor(
      storage: const FlutterSecureStorage(),
      retryDio: retryDio,
      onUnauthenticated: ref.read(onUnauthenticatedProvider),
    ),
  );

  return dio;
}