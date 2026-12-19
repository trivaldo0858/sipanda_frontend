// lib/features/pemeriksaan/services/pemeriksaan_service.dart

import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/constants/api_constants.dart';
import '../models/pemeriksaan_model.dart';

class PemeriksaanService {
  final Dio _dio = ApiClient.instance.dio;

  Map<String, dynamic> _asMap(dynamic v) {
    if (v is Map<String, dynamic>) return v;
    if (v is Map) return v.map((k, val) => MapEntry(k.toString(), val));
    return <String, dynamic>{};
  }

  List _extractList(dynamic body) {
    final map = _asMap(body);
    final data = map['data'];
    if (data is List) return data;
    final dataMap = _asMap(data);
    if (dataMap['data'] is List) return dataMap['data'] as List;
    if (body is List) return body;
    return const [];
  }

  Future<List<PemeriksaanModel>> getList({String? nikAnak}) async {
    try {
      final res = await _dio.get(
        ApiConstants.pemeriksaan,
        queryParameters: nikAnak != null ? {'nik_anak': nikAnak} : null,
      );
      final data = _extractList(res.data);
      return data
          .whereType<Map>()
          .map((e) => PemeriksaanModel.fromJson(_asMap(e)))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  Future<PemeriksaanModel> catat({
    required String nikAnak,
    required String tglPeriksa,
    required double beratBadan,
    required double tinggiBadan,
    required double lingkarKepala,
    String? keluhan,
    int? idJadwal,
  }) async {
    try {
      final res = await _dio.post(
        ApiConstants.pemeriksaan,
        data: {
          'nik_anak': nikAnak,
          'tgl_periksa': tglPeriksa,
          'berat_badan': beratBadan,
          'tinggi_badan': tinggiBadan,
          'lingkar_kepala': lingkarKepala,
          if (keluhan != null && keluhan.isNotEmpty) 'keluhan': keluhan,
          if (idJadwal != null) 'id_jadwal': idJadwal,
        },
      );
      final map = _asMap(res.data);
      final payload = _asMap(map['data']).isNotEmpty ? _asMap(map['data']) : map;
      return PemeriksaanModel.fromJson(payload);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  Future<void> hapus(int idPeriksa) async {
    try {
      await _dio.delete(ApiConstants.pemeriksaanDelete(idPeriksa));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
