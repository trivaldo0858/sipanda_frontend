import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

class AnakService {
  final Dio _dio = ApiClient.instance.dio;

  /// Mengambil daftar anak yang terikat dengan akun Orang Tua yang sedang login.
  Future<List<Map<String, dynamic>>> fetchAnakOrangTua() async {
    try {
      final response = await _dio.get(ApiConstants.anak);
      final raw = response.data['data'];

      // Backend mengembalikan paginator: { data: { data: [ ... ] } }
      final List<dynamic> items = raw is List
          ? raw
          : (raw is Map<String, dynamic> ? (raw['data'] as List? ?? []) : []);

      return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
