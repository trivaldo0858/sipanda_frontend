// lib/features/bidan_konsultasi/services/bidan_konsultasi_service.dart

import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/bidan_konsultasi_model.dart';

class BidanKonsultasiService {
  final Dio _dio;

  BidanKonsultasiService({Dio? dio}) : _dio = dio ?? ApiClient.instance.dio;

  /// Daftar konsultasi aktif & menunggu milik Bidan.
  Future<({BidanKonsultasi? aktif, List<BidanKonsultasi> menunggu})> getList() async {
    try {
      final response = await _dio.get(ApiConstants.bidanKonsultasi);
      final data = _asMap(_asMap(response.data)['data']);
      final aktifJson = data['aktif'];
      final menungguJson = data['menunggu'];

      return (
        aktif: aktifJson is Map<String, dynamic>
            ? BidanKonsultasi.fromJson(aktifJson)
            : null,
        menunggu: (menungguJson as List? ?? [])
            .map(
              (item) => BidanKonsultasi.fromJson(item as Map<String, dynamic>),
            )
            .toList(),
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<BidanKonsultasiDetail> getDetail(int id) async {
    try {
      final response = await _dio.get(ApiConstants.bidanKonsultasiDetail(id));
      return BidanKonsultasiDetail.fromJson(
        _asMap(_asMap(response.data)['data']),
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> accept(int id) async {
    try {
      await _dio.post(
        ApiConstants.bidanKonsultasiAccept(id),
        data: <String, dynamic>{},
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<KonsultasiPesan> send(int id, String message) async {
    try {
      final response = await _dio.post(
        ApiConstants.bidanKonsultasiSend(id),
        data: {'message': message},
      );
      return KonsultasiPesan.fromJson(
        _asMap(_asMap(response.data)['message']),
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> end(int id) async {
    try {
      await _dio.post(
        ApiConstants.bidanKonsultasiEnd(id),
        data: <String, dynamic>{},
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<List<KonsultasiPesan>> getMessages(int id, {int after = 0}) async {
    try {
      final response = await _dio.get(
        ApiConstants.bidanKonsultasiMessages(id),
        queryParameters: {'after': after},
      );
      final data = _asMap(response.data)['data'];
      return (data as List? ?? [])
          .map(
            (item) => KonsultasiPesan.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    return <String, dynamic>{};
  }
}
