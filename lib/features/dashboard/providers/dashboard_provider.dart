// lib/features/dashboard/providers/dashboard_provider.dart

import 'package:flutter/material.dart';
import '../models/dashboard_model.dart';
import '../services/dashboard_service.dart';

enum DashboardStatus { initial, loading, loaded, error }

class DashboardProvider extends ChangeNotifier {
  final DashboardService _service;

  DashboardProvider({DashboardService? service})
      : _service = service ?? DashboardService();

  DashboardStatus _status = DashboardStatus.initial;
  String? _errorMessage;

  DashboardKader? _kaderData;
  DashboardBidan? _bidanData;
  DashboardOrtu? _ortuData;

  DashboardStatus get status => _status;
  String? get errorMessage => _errorMessage;
  DashboardKader? get kaderData => _kaderData;
  DashboardBidan? get bidanData => _bidanData;
  DashboardOrtu? get ortuData => _ortuData;
  bool get isLoading => _status == DashboardStatus.loading;

  Future<void> loadKader() async {
    _status = DashboardStatus.loading;
    notifyListeners();
    try {
      _kaderData = await _service.getDashboardKader();
      _status = DashboardStatus.loaded;
    } catch (e) {
      _errorMessage = e.toString();
      _status = DashboardStatus.error;
    }
    notifyListeners();
  }

  Future<void> loadBidan() async {
    _status = DashboardStatus.loading;
    notifyListeners();
    try {
      _bidanData = await _service.getDashboardBidan();
      _status = DashboardStatus.loaded;
    } catch (e) {
      _errorMessage = e.toString();
      _status = DashboardStatus.error;
    }
    notifyListeners();
  }

  Future<void> loadOrtu() async {
    _status = DashboardStatus.loading;
    notifyListeners();
    try {
      _ortuData = await _service.getDashboardOrtu();
      _status = DashboardStatus.loaded;
    } catch (e) {
      _errorMessage = e.toString();
      _status = DashboardStatus.error;
    }
    notifyListeners();
  }

  void refresh(String role) {
    final normalized = role.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
    switch (normalized) {
      case 'kader':
      case 'posyandu':
      case 'kaderposyandu':
        loadKader();
        break;
      case 'bidan':
        loadBidan();
        break;
      case 'orangtua':
      case 'ortu':
        loadOrtu();
        break;
    }
  }
}
