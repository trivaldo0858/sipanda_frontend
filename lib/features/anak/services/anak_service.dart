// lib/features/anak/services/anak_service.dart

import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/constants/api_constants.dart';
import '../../auth/models/auth_model.dart';
import '../models/anak_model.dart';

class AnakService {
  final Dio _dio = ApiClient.instance.dio;

  // ── GET LIST ANAK ─────────────────────────────────────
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

  Future<List<AnakModel>> getAnakList({String? search, int? idPosyandu}) async {
    try {
      final res = await _dio.get(
        ApiConstants.anak,
        queryParameters: {
          if (search != null) 'search': search,
          if (idPosyandu != null) 'id_posyandu': idPosyandu,
        },
      );
      final data = _extractList(res.data);
      return data
          .whereType<Map>()
          .map((e) => AnakModel.fromJson(_asMap(e)))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  // ── GET POSYANDU BINAAN BIDAN ─────────────────────────
  Future<List<PosyanduItem>> getBidanPosyandu() async {
    try {
      final res = await _dio.get(ApiConstants.bidanPosyandu);
      final data = _extractList(res.data);
      return data
          .whereType<Map>()
          .map((e) => PosyanduItem.fromJson(_asMap(e)))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  // ── GET DETAIL ANAK ───────────────────────────────────
  Future<AnakModel> getAnakDetail(String nikAnak) async {
    try {
      final res = await _dio.get(ApiConstants.anakDetail(nikAnak));
      final map = _asMap(res.data);
      final payload = _asMap(map['data']).isNotEmpty ? _asMap(map['data']) : map;
      return AnakModel.fromJson(payload);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  // ── TAMBAH ANAK (KF-004) ──────────────────────────────
  Future<AnakModel> tambahAnak({
    required String nikAnak,
    required String namaAnak,
    required String namaIbu,
    required String tglLahir,
    required String jenisKelamin,
    required String namaAyah,
    required String alamat,
    String? noTelpIbu,
  }) async {
    try {
      final res = await _dio.post(
        ApiConstants.anak,
        data: {
          'nik_anak': nikAnak,
          'nama_anak': namaAnak,
          'nama_ibu': namaIbu,
          'tgl_lahir': tglLahir,
          'jenis_kelamin': jenisKelamin,
          'nama_ayah': namaAyah,
          'alamat': alamat,
          'no_telp_ibu': ?noTelpIbu,
        },
      );
      final map = _asMap(res.data);
      final payload = _asMap(map['data']).isNotEmpty ? _asMap(map['data']) : map;
      return AnakModel.fromJson(payload);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  // ── UPDATE ANAK ───────────────────────────────────────
  Future<AnakModel> updateAnak({
    required String nikAnak,
    required String namaAnak,
    required String namaIbu,
    required String tglLahir,
    required String jenisKelamin,
    required String namaAyah,
  }) async {
    try {
      final res = await _dio.put(
        ApiConstants.anakUpdate(nikAnak),
        data: {
          'nama_anak': namaAnak,
          'nama_ibu': namaIbu,
          'tgl_lahir': tglLahir,
          'jenis_kelamin': jenisKelamin,
          'nama_ayah': namaAyah,
        },
      );
      final map = _asMap(res.data);
      final payload = _asMap(map['data']).isNotEmpty ? _asMap(map['data']) : map;
      return AnakModel.fromJson(payload);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  // ── HAPUS ANAK ────────────────────────────────────────
  Future<void> hapusAnak(String nikAnak) async {
    try {
      await _dio.delete(ApiConstants.anakDelete(nikAnak));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
