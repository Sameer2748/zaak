import 'package:dio/dio.dart';

class ApiClient {
  final Dio dio;
  static const String baseUrl = 'http://127.0.0.1:3000/api'; // Use local IP for real device

  Function()? onAuthFailure;

  ApiClient() : dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 3),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  ) {
    dio.interceptors.add(InterceptorsWrapper(
      onError: (e, handler) {
        if (e.response?.statusCode == 401) {
          onAuthFailure?.call();
        }
        return handler.next(e);
      },
    ));
  }

  void setAuthToken(String token) {
    dio.options.headers['Authorization'] = 'Bearer $token';
  }

  void clearAuthToken() {
    dio.options.headers.remove('Authorization');
  }
}
