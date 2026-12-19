// lib/features/jadwal/services/jadwal_service.dart

import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/constants/api_constants.dart';
import '../models/jadwal_model.dart';

class JadwalService {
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

  Future<List<JadwalModel>> getList({String? filter}) async {
    try {
      final res = await _dio.get(
        ApiConstants.jadwal,
        queryParameters: filter != null ? {'filter': filter} : null,
      );
      final data = _extractList(res.data);
      return data
          .whereType<Map>()
          .map((e) => JadwalModel.fromJson(_asMap(e)))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  Future<JadwalModel> buat({
    required String tglKegiatan,
    required String lokasi,
    String? agenda,
  }) async {
    try {
      final res = await _dio.post(
        ApiConstants.jadwal,
        data: {
          'tgl_kegiatan': tglKegiatan,
          'lokasi': lokasi,
          if (agenda != null && agenda.isNotEmpty) 'agenda': agenda,
        },
      );
      final map = _asMap(res.data);
      final payload = _asMap(map['data']).isNotEmpty ? _asMap(map['data']) : map;
      return JadwalModel.fromJson(payload);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  Future<JadwalModel> update({
    required int idJadwal,
    required String tglKegiatan,
    required String lokasi,
    String? agenda,
  }) async {
    try {
      final res = await _dio.put(
        ApiConstants.jadwalUpdate(idJadwal),
        data: {
          'tgl_kegiatan': tglKegiatan,
          'lokasi': lokasi,
          'agenda': agenda,
        },
      );
      final map = _asMap(res.data);
      final payload = _asMap(map['data']).isNotEmpty ? _asMap(map['data']) : map;
      return JadwalModel.fromJson(payload);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  Future<void> hapus(int idJadwal) async {
    try {
      await _dio.delete(ApiConstants.jadwalDelete(idJadwal));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
