import 'package:dio/dio.dart';

class ApiService {
  ApiService({Dio? dio, this.baseUrl = 'http://10.0.2.2:8080'})
      : _dio = dio ?? Dio(BaseOptions(baseUrl: baseUrl, connectTimeout: const Duration(seconds: 15), receiveTimeout: const Duration(seconds: 20), headers: {'Accept': 'application/json'}));

  final Dio _dio;
  final String baseUrl;

  Future<Response<dynamic>> post(String path, {Map<String, dynamic>? data}) => _dio.post(path, data: data);
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) => _dio.get(path, queryParameters: queryParameters);
  Future<Response<dynamic>> put(String path, {Map<String, dynamic>? data}) => _dio.put(path, data: data);

  void setAccessToken(String? token) {
    if (token == null || token.isEmpty) {
      _dio.options.headers.remove('Authorization');
    } else {
      _dio.options.headers['Authorization'] = 'Bearer $token';
    }
  }
}

class ApiEndpoints {
  static const register = '/api/v1/auth/register';
  static const sendLoginOtp = '/api/v1/auth/login/send-otp';
  static const verifyRegistrationOtp = '/api/v1/auth/register/verify-otp';
  static const verifyLoginOtp = '/api/v1/auth/login/verify-otp';
  static const resendOtp = '/api/v1/auth/resend-otp';
  static const addresses = '/api/v1/customers/addresses';
  static const me = '/api/v1/customers/me';
}
