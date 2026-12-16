// lib/features/bidan_konsultasi/providers/bidan_konsultasi_provider.dart

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/bidan_konsultasi_model.dart';
import '../services/bidan_konsultasi_service.dart';

enum BidanKonsultasiStatus { initial, loading, loaded, error }

class BidanKonsultasiProvider extends ChangeNotifier {
  final BidanKonsultasiService _service;

  BidanKonsultasiProvider({BidanKonsultasiService? service})
    : _service = service ?? BidanKonsultasiService();

  BidanKonsultasiStatus _status = BidanKonsultasiStatus.initial;
  String? _errorMessage;
  BidanKonsultasi? _aktif;
  List<BidanKonsultasi> _menunggu = [];
  BidanKonsultasiDetail? _detail;
  bool _isSending = false;
  bool _isActing = false;
  int _lastMessageId = 0;
  Timer? _pollTimer;

  BidanKonsultasiStatus get status => _status;
  String? get errorMessage => _errorMessage;
  BidanKonsultasi? get aktif => _aktif;
  List<BidanKonsultasi> get menunggu => List.unmodifiable(_menunggu);
  BidanKonsultasiDetail? get detail => _detail;
  bool get isLoading => _status == BidanKonsultasiStatus.loading;
  bool get isSending => _isSending;
  bool get isActing => _isActing;

  bool get hasData => _aktif != null || _menunggu.isNotEmpty;

  Future<void> loadList({bool silent = false}) async {
    if (!silent) {
      _status = BidanKonsultasiStatus.loading;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final result = await _service.getList();
      _aktif = result.aktif;
      _menunggu = result.menunggu;
      _status = BidanKonsultasiStatus.loaded;
      _errorMessage = null;
    } catch (error) {
      _status = BidanKonsultasiStatus.error;
      _errorMessage = _messageFrom(error);
    }

    notifyListeners();
  }

  Future<bool> openDetail(int id) async {
    try {
      final detail = await _service.getDetail(id);
      _detail = detail;
      _lastMessageId = detail.messages.isEmpty
          ? 0
          : detail.messages.map((m) => m.id).reduce((a, b) => a > b ? a : b);
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = _messageFrom(error);
      notifyListeners();
      return false;
    }
  }

  Future<bool> accept(int id) async {
    if (_isActing) return false;
    _isActing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _service.accept(id);
      await loadList(silent: true);
      return true;
    } catch (error) {
      _errorMessage = _messageFrom(error);
      return false;
    } finally {
      _isActing = false;
      notifyListeners();
    }
  }

  Future<bool> sendMessage(int id, String value) async {
    final text = value.trim();
    if (text.isEmpty || _isSending || _detail == null) return false;

    _isSending = true;
    _errorMessage = null;

    final optimistic = KonsultasiPesan(
      id: -DateTime.now().millisecondsSinceEpoch,
      pengirim: 'bidan',
      isi: text,
      createdAt: DateTime.now().toIso8601String(),
    );
    _detail = _copyDetailWith([..._detail!.messages, optimistic]);
    notifyListeners();

    try {
      final message = await _service.send(id, text);
      final messages = _detail!.messages
          .where((item) => item.id != optimistic.id)
          .toList();
      messages.add(message);
      _detail = _copyDetailWith(messages);
      _lastMessageId = message.id > _lastMessageId ? message.id : _lastMessageId;
      return true;
    } catch (error) {
      _detail = _copyDetailWith(
        _detail!.messages.where((item) => item.id != optimistic.id).toList(),
      );
      _errorMessage = _messageFrom(error);
      return false;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  Future<bool> endConsultation(int id) async {
    if (_isActing) return false;
    _isActing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _service.end(id);
      stopPolling();
      _detail = null;
      _lastMessageId = 0;
      await loadList(silent: true);
      return true;
    } catch (error) {
      _errorMessage = _messageFrom(error);
      return false;
    } finally {
      _isActing = false;
      notifyListeners();
    }
  }

  void startPolling(int id) {
    if (_pollTimer != null) return;
    _pollTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => pollMessages(id),
    );
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> pollMessages(int id) async {
    if (_isSending) return;

    try {
      final messages = await _service.getMessages(id, after: _lastMessageId);
      if (messages.isEmpty) return;

      final current = _detail?.messages ?? <KonsultasiPesan>[];
      final knownIds = current.map((message) => message.id).toSet();
      final fresh = messages.where((m) => !knownIds.contains(m.id)).toList();
      if (fresh.isEmpty) return;

      final merged = [...current, ...fresh]
        ..sort((a, b) => a.id.compareTo(b.id));
      _detail = _copyDetailWith(merged);
      _lastMessageId = merged.isEmpty
          ? _lastMessageId
          : (merged.last.id > _lastMessageId ? merged.last.id : _lastMessageId);
      notifyListeners();
    } catch (_) {
      // Polling bersifat background; error tidak mengganggu percakapan.
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void resetDetail() {
    stopPolling();
    _detail = null;
    _lastMessageId = 0;
    notifyListeners();
  }

  BidanKonsultasiDetail _copyDetailWith(List<KonsultasiPesan> messages) {
    final current = _detail!;
    return BidanKonsultasiDetail(
      konsultasi: current.konsultasi,
      anak: current.anak,
      pemeriksaanTerakhir: current.pemeriksaanTerakhir,
      riwayatPemeriksaan: current.riwayatPemeriksaan,
      prediksi: current.prediksi,
      messages: messages,
    );
  }

  String _messageFrom(Object error) {
    if (error is ApiException) return error.message;
    return 'Terjadi kesalahan. Silakan coba kembali.';
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}
