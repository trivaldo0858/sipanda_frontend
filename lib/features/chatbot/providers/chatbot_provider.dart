import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_exception.dart';
import '../models/chatbot_model.dart';
import '../services/chatbot_service.dart';

enum ChatbotStatus { initial, loading, ready, error }

class ChatbotProvider extends ChangeNotifier {
  final ChatbotService _service;

  ChatbotProvider({ChatbotService? service})
    : _service = service ?? ChatbotService();

  ChatbotStatus _status = ChatbotStatus.initial;
  String? _errorMessage;
  String? _authToken;
  List<ChatMessage> _messages = [];
  List<String> _quickQuestions = [];
  ChatContact _contact = const ChatContact();
  String? _childName;
  ChatbotParentInfo _parentInfo = const ChatbotParentInfo();
  int _lastId = 0;
  bool _isSending = false;
  bool _isSearching = false;
  List<ChatMessage> _searchResults = [];
  Timer? _pollTimer;
  bool _freshStart = true;

  ChatbotStatus get status => _status;
  String? get errorMessage => _errorMessage;
  String? get authToken => _authToken;
  List<ChatMessage> get messages => List.unmodifiable(_messages);
  List<String> get quickQuestions => List.unmodifiable(_quickQuestions);
  ChatContact get contact => _contact;
  String? get childName => _childName;
  bool get freshStart => _freshStart;
  String? get motherName => _parentInfo.motherName;
  String? get fatherName => _parentInfo.fatherName;
  String get greeting {
    final hasMother = motherName != null;
    final hasFather = fatherName != null;
    if (hasMother && hasFather) return 'Halo, Ayah dan Bunda!';
    if (hasMother) return 'Halo, Bunda $motherName!';
    if (hasFather) return 'Halo, Ayah $fatherName!';
    return 'Halo, Ayah/Bunda!';
  }

  bool get isLoading => _status == ChatbotStatus.loading;
  bool get isSending => _isSending;
  bool get isSearching => _isSearching;
  List<ChatMessage> get searchResults => List.unmodifiable(_searchResults);

  bool get hasUserMessage =>
      _messages.any((message) => message.sender == 'orang_tua');

  Future<void> load({bool force = false}) async {
    if (_status == ChatbotStatus.loading ||
        (_status == ChatbotStatus.ready && !force)) {
      return;
    }

    _status = ChatbotStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      _authToken = prefs.getString('auth_token');
      final data = await _service.bootstrap();
      ChatbotParentInfo? parentInfo;
      try {
        parentInfo = await _service.currentChildParentInfo();
      } catch (_) {
        // Nama orang tua bersifat pelengkap; percakapan tetap dapat dimuat.
      }
      _messages = data.messages;
      _quickQuestions = data.quickQuestions;
      _contact = data.contact;
      _childName = data.childName;
      _parentInfo = parentInfo ?? const ChatbotParentInfo();
      _lastId = _largestMessageId(_messages);
      _status = ChatbotStatus.ready;
    } catch (error) {
      _status = ChatbotStatus.error;
      _errorMessage = _messageFrom(error);
    }

    notifyListeners();
  }

  void startPolling() {
    if (_pollTimer != null) return;
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => poll());
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }

  Future<bool> sendMessage(String value, {String? photoPath}) async {
    final text = value.trim();
    if ((text.isEmpty && (photoPath == null || photoPath.isEmpty)) ||
        _isSending) {
      return false;
    }

    final consultationActive = _contact.activeStatus == 'sedang_dilayani';
    if (photoPath != null && !consultationActive) {
      _errorMessage =
          'Lampiran hanya dapat dikirim saat Live Chat Bidan aktif.';
      notifyListeners();
      return false;
    }

    final optimistic = ChatMessage(
      id: -DateTime.now().millisecondsSinceEpoch,
      sender: 'orang_tua',
      content: text,
      sources: const [],
      type: 'text',
      createdAt: DateTime.now(),
      attachments: const [],
      optimistic: !consultationActive,
    );

    if (!consultationActive) {
      _messages = [..._messages, optimistic];
    }
    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (consultationActive) {
        final message = await _service.sendConsultationMessage(
          message: text.isEmpty ? null : text,
          photoPath: photoPath,
        );
        _appendMessage(message);
      } else {
        final result = await _service.send(text);
        if (result.message != null) _appendMessage(result.message!);
        if (result.contact != null) _contact = result.contact!;
      }
      _freshStart = false;
      notifyListeners();
      return true;
    } catch (error) {
      _messages = _messages
          .where((message) => message.id != optimistic.id)
          .toList();
      _errorMessage = _messageFrom(error);
      return false;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  Future<void> poll() async {
    if (_status != ChatbotStatus.ready || _isSending || _isSearching) return;

    try {
      final result = await _service.poll(after: _lastId);
      for (final message in result.messages) {
        _appendMessage(message);
      }
      if (result.activeConsultation != null) {
        _contact = result.activeConsultation!;
      } else if (_contact.hasActiveConsultation) {
        _contact = ChatContact(
          visible: _contact.visible,
          active: false,
          nextSchedule: _contact.nextSchedule,
        );
      }
      _errorMessage = null;
      notifyListeners();
    } catch (_) {
      // Polling bersifat background; error tidak mengganggu percakapan aktif.
    }
  }

  Future<void> requestConsultation() async {
    final status = _contact.activeStatus;
    if (status == 'menunggu' || status == 'sedang_dilayani' || _contact.hasActiveConsultation) {
      _errorMessage = 'Konsultasi sudah aktif. Tunggu respons bidan atau selesaikan konsultasi sebelumnya.';
      notifyListeners();
      return;
    }

    _errorMessage = null;
    notifyListeners();
    try {
      _contact = await _service.requestConsultation();
      _errorMessage = null;
    } catch (error) {
      _errorMessage = _messageFrom(error);
    }
    notifyListeners();
  }

  Future<void> cancelConsultation() async {
    _errorMessage = null;
    notifyListeners();
    try {
      await _service.cancelConsultation();
      _contact = ChatContact(
        visible: _contact.visible,
        active: false,
        nextSchedule: _contact.nextSchedule,
        hasActiveConsultation: false,
        activeStatus: null,
      );
    } catch (error) {
      _errorMessage = _messageFrom(error);
    }
    notifyListeners();
  }

  Future<void> endConsultation() async {
    _errorMessage = null;
    notifyListeners();
    try {
      await _service.endConsultation();
      _contact = ChatContact(
        visible: _contact.visible,
        active: false,
        nextSchedule: _contact.nextSchedule,
        hasActiveConsultation: false,
        activeStatus: null,
      );
    } catch (error) {
      _errorMessage = _messageFrom(error);
    }
    notifyListeners();
  }

  Future<void> search(String value) async {
    final query = value.trim();
    if (query.isEmpty) {
      _isSearching = false;
      _searchResults = [];
      notifyListeners();
      return;
    }
    _isSearching = true;
    notifyListeners();
    try {
      _searchResults = await _service.search(query);
    } catch (error) {
      _errorMessage = _messageFrom(error);
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  // ── GET Riwayat Pesan Konsultasi untuk Bidan ────────────
  Future<void> loadConsultationMessages() async {
    try {
      final list = await _service.getConsultationMessages();
      _messages.insertAll(0, list);
      _lastId = _largestMessageId(_messages);
      notifyListeners();
    } catch (error) {
      _errorMessage = _messageFrom(error);
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void showError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void resetFreshStart() {
    _freshStart = true;
    notifyListeners();
  }

  void markFreshStartComplete() {
    _freshStart = false;
    notifyListeners();
  }

  void _appendMessage(ChatMessage message) {
    if (_messages.any((item) => item.id == message.id)) return;
    _messages = [..._messages, message];
    _lastId = math.max(_lastId, message.id);
  }

  int _largestMessageId(List<ChatMessage> messages) {
    var largest = 0;
    for (final message in messages) {
      largest = math.max(largest, message.id);
    }
    return largest;
  }

  String _messageFrom(Object error) {
    if (error is ApiException) return error.message;
    return 'Terjadi kesalahan. Silakan coba kembali.';
  }
}
