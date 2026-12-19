// lib/features/auth/providers/auth_provider.dart

import 'package:flutter/material.dart';
import '../models/auth_model.dart';
import '../services/auth_service.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final AuthService _service;

  AuthProvider({AuthService? service}) : _service = service ?? AuthService();

  AuthStatus _status = AuthStatus.initial;
  AuthUser? _user;
  String? _errorMessage;
  bool _sessionInitialized = false;

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == AuthStatus.loading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get sessionInitialized => _sessionInitialized;

  List<PosyanduItem> _posyanduList = [];
  bool _posyanduLoading = false;
  String? _posyanduError;

  List<PosyanduItem> get posyanduList => _posyanduList;
  bool get posyanduLoading => _posyanduLoading;
  String? get posyanduError => _posyanduError;

  // ── Cek session saat app start ────────────────────────
  Future<void> checkSession() async {
    if (_sessionInitialized) return;
    final loggedIn = await _service.isLoggedIn();
    if (loggedIn) {
      // Load user lengkap dari SharedPreferences
      final savedUser = await _service.loadUserFromSession();
      if (savedUser == null) {
        // Sesi tersimpan tidak lengkap/korup: bersihkan agar tidak stale.
        await _service.clearSession();
        _user = null;
        _status = AuthStatus.unauthenticated;
      } else {
        _user = savedUser;
        _status = AuthStatus.authenticated;
      }
    } else {
      _user = null;
      _status = AuthStatus.unauthenticated;
    }
    _sessionInitialized = true;
    notifyListeners();
  }

  /// Dipanggil interceptor saat token ditolak server (401).
  Future<void> handleUnauthorized() async {
    if (_status == AuthStatus.unauthenticated && _user == null) return;
    await _service.clearSession();
    _user = null;
    _status = AuthStatus.unauthenticated;
    _sessionInitialized = true;
    _posyanduList = [];
    _posyanduError = null;
    notifyListeners();
  }

  // ── Load daftar posyandu ──────────────────────────────
  Future<void> loadPosyanduList() async {
    if (_posyanduList.isNotEmpty || _posyanduLoading) return;
    _posyanduLoading = true;
    _posyanduError = null;
    notifyListeners();
    try {
      _posyanduList = await _service.getPosyanduList();
    } catch (e) {
      _posyanduError = e.toString();
    } finally {
      _posyanduLoading = false;
      notifyListeners();
    }
  }

  // ── Login Kader ───────────────────────────────────────
  Future<bool> loginKader({
    required int idPosyandu,
    required String passwordKader,
  }) async {
    _setLoading();
    try {
      _user = await _service.loginKader(
        idPosyandu: idPosyandu,
        passwordKader: passwordKader,
      );
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Login Bidan ───────────────────────────────────────
  Future<bool> loginBidan({
    required String username,
    required String password,
  }) async {
    _setLoading();
    try {
      _user = await _service.loginBidan(username: username, password: password);
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Login Orang Tua ───────────────────────────────────
  Future<bool> loginOrangTua({
    required String nikAnak,
    required String tglLahir,
  }) async {
    _setLoading();
    try {
      _user = await _service.loginOrangTua(
        nikAnak: nikAnak,
        tglLahir: tglLahir,
      );
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // ── Logout ────────────────────────────────────────────
  Future<void> logout() async {
    await _service.logout();
    _user = null;
    _status = AuthStatus.unauthenticated;
    _sessionInitialized = true;
    _posyanduList = [];
    _posyanduError = null;
    notifyListeners();
  }

  // ── Private helpers ───────────────────────────────────
  void _setLoading() {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
  }

  void _setError(String message) {
    _status = AuthStatus.error;
    _errorMessage = message;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    if (_status == AuthStatus.error) {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }
}
