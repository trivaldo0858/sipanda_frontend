import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/chatbot_model.dart';

class ChatbotService {
  final Dio _dio;

  ChatbotService({Dio? dio}) : _dio = dio ?? ApiClient.instance.dio;

  Future<ChatbotBootstrap> bootstrap() async {
    try {
      final response = await _dio.get(ApiConstants.chatbotBootstrap);
      return ChatbotBootstrap.fromJson(_asMap(response.data));
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<ChatbotParentInfo?> currentChildParentInfo() async {
    try {
      final response = await _dio.get(ApiConstants.anak);
      final payload = _asMap(response.data)['data'];
      final records = payload is Map ? payload['data'] : payload;
      if (records is! List || records.isEmpty) return null;

      return ChatbotParentInfo.fromJson(_asMap(records.first));
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<ChatbotSendResult> send(String message) async {
    try {
      final response = await _dio.post(
        ApiConstants.chatbotSend,
        data: {'message': message},
      );
      return ChatbotSendResult.fromJson(_asMap(response.data));
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<ChatbotPollResult> poll({required int after}) async {
    try {
      final response = await _dio.get(
        ApiConstants.chatbotMessages,
        queryParameters: {'after': after},
      );
      return ChatbotPollResult.fromJson(_asMap(response.data));
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<List<ChatMessage>> search(String query) async {
    try {
      final response = await _dio.get(
        ApiConstants.chatbotSearch,
        queryParameters: {'q': query},
      );
      final messages = _asMap(response.data)['messages'];
      if (messages is! List) return [];
      return messages
          .map((item) => ChatMessage.fromJson(_asMap(item)))
          .toList();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<ChatContact> requestConsultation() async {
    try {
      final response = await _dio.post(
        ApiConstants.chatbotConsultationRequest,
        data: <String, dynamic>{},
      );
      return ChatContact.fromJson(
        _asMap(_asMap(response.data)['contact_bidan']),
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<ChatMessage> sendConsultationMessage({
    String? message,
    String? photoPath,
  }) async {
    try {
      final form = FormData();
      if (message != null && message.trim().isNotEmpty) {
        form.fields.add(MapEntry('message', message.trim()));
      }
      if (photoPath != null && photoPath.isNotEmpty) {
        form.files.add(
          MapEntry('photo', await MultipartFile.fromFile(photoPath)),
        );
      }
      final response = await _dio.post(
        ApiConstants.chatbotConsultationMessage,
        data: form,
      );
      return ChatMessage.fromJson(_asMap(_asMap(response.data)['message']));
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> cancelConsultation() async {
    try {
      await _dio.post(
        ApiConstants.chatbotConsultationCancel,
        data: <String, dynamic>{},
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> endConsultation() async {
    try {
      await _dio.post(
        ApiConstants.chatbotConsultationEnd,
        data: {'confirm': true},
      );
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  // ── GET Riwayat Pesan Konsultasi untuk Bidan ────────────
  Future<List<ChatMessage>> getConsultationMessages() async {
    try {
      final response = await _dio.get(ApiConstants.chatbotMessages);
      final messages = _asMap(response.data)['messages'];
      if (messages is! List) return [];
      return messages
          .map((item) => ChatMessage.fromJson(_asMap(item)))
          .toList()
        ..sort((a, b) => b.id.compareTo(a.id));
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return <String, dynamic>{};
}
