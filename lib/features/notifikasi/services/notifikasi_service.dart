// lib/features/notifikasi/services/notifikasi_service.dart

import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/constants/api_constants.dart';
import '../models/notifikasi_model.dart';

class NotifikasiService {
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

  Future<List<NotifikasiModel>> getList() async {
    try {
      final res = await _dio.get(ApiConstants.notifikasi);
      final data = _extractList(res.data);
      return data
          .whereType<Map>()
          .map((e) => NotifikasiModel.fromJson(_asMap(e)))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final res = await _dio.get(ApiConstants.notifUnreadCount);
      final map = _asMap(res.data);
      final data = _asMap(map['data']);
      final count = data['unread_count'] ?? map['unread_count'] ?? 0;
      if (count is int) return count;
      return int.tryParse(count.toString()) ?? 0;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> markRead(int idNotifikasi) async {
    try {
      await _dio.post(ApiConstants.notifRead(idNotifikasi));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> markAllRead() async {
    try {
      await _dio.post(ApiConstants.notifMarkAllRead);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> delete(int idNotifikasi) async {
    try {
      await _dio.delete(ApiConstants.notifDelete(idNotifikasi));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
