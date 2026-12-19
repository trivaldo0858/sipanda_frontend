// lib/core/network/api_client.dart

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  late final Dio _dio;

  /// Dipanggil saat server mengembalikan 401 agar state auth ikut direset.
  Future<void> Function()? onUnauthorized;

  void init() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    _dio.interceptors.addAll([_AuthInterceptor(this), _LogInterceptor()]);
  }

  Dio get dio => _dio;
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._client);

  final ApiClient _client;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      try {
        final callback = _client.onUnauthorized;
        if (callback != null) {
          await callback();
        } else {
          // Fallback bila callback belum terpasang.
          final prefs = await SharedPreferences.getInstance();
          for (final key in [
            'auth_token',
            'auth_role',
            'auth_user',
            'auth_user_id',
            'auth_nama_bidan',
            'auth_nama_kader',
            'auth_nama_ibu',
            'auth_nama_ayah',
            'auth_nik_ortu',
            'auth_alamat',
            'auth_nik_anak',
            'auth_nama_anak',
            'auth_tgl_lahir_anak',
            'auth_jenis_kelamin_anak',
            'auth_umur_bulan_anak',
            'auth_umur_format_anak',
            'auth_posyandu_id',
            'auth_nama_posyandu',
          ]) {
            await prefs.remove(key);
          }
        }
      } catch (_) {
        // Jangan menutupi error 401 asli jika callback gagal.
      }
    }
    handler.next(err);
  }
}

class _LogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // ignore: avoid_print
    print('[API] ${options.method} ${options.path}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    // ignore: avoid_print
    print('[API OK] ${response.statusCode} ${response.requestOptions.path}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // ignore: avoid_print
    print('[API ERR] ${err.response?.statusCode} ${err.message}');
    handler.next(err);
  }
}
