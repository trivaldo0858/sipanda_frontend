// lib/features/pemeriksaan/models/pemeriksaan_model.dart

import 'package:flutter/material.dart';

class PemeriksaanModel {
  final int idPeriksa;
  final String nikAnak;
  final int idPosyandu;
  final String tglPeriksa;
  final double? beratBadan;
  final double? tinggiBadan;
  final double? lingkarKepala;
  final String? keluhan;
  final String statusValidasi;
  final String? catatanValidasi;
  final String? namaAnak;
  final String? nipBidan;

  PemeriksaanModel({
    required this.idPeriksa,
    required this.nikAnak,
    required this.idPosyandu,
    required this.tglPeriksa,
    this.beratBadan,
    this.tinggiBadan,
    this.lingkarKepala,
    this.keluhan,
    required this.statusValidasi,
    this.catatanValidasi,
    this.namaAnak,
    this.nipBidan,
  });

  factory PemeriksaanModel.fromJson(Map<String, dynamic> json) {
    int asInt(dynamic v, {int fallback = 0}) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '') ?? fallback;
    }
    double? asDouble(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString());
    }
    String asString(dynamic v, {String fallback = ''}) {
      if (v == null) return fallback;
      final s = v.toString();
      return s.isEmpty ? fallback : s;
    }
    Map<String, dynamic>? asMap(dynamic v) {
      if (v is Map<String, dynamic>) return v;
      if (v is Map) return v.map((k, val) => MapEntry(k.toString(), val));
      return null;
    }

    final anak = asMap(json['anak']);

    return PemeriksaanModel(
      idPeriksa: asInt(json['id_periksa']),
      nikAnak: asString(json['nik_anak']),
      idPosyandu: asInt(json['id_posyandu']),
      tglPeriksa: asString(json['tgl_periksa']),
      beratBadan: asDouble(json['berat_badan']),
      tinggiBadan: asDouble(json['tinggi_badan']),
      lingkarKepala: asDouble(json['lingkar_kepala']),
      keluhan: asString(json['keluhan']).isNotEmpty ? asString(json['keluhan']) : null,
      statusValidasi: asString(json['status_validasi'], fallback: 'Menunggu'),
      catatanValidasi: asString(json['catatan_validasi']).isNotEmpty ? asString(json['catatan_validasi']) : null,
      namaAnak: asString(anak?['nama_anak']).isNotEmpty ? asString(anak?['nama_anak']) : null,
      nipBidan: asString(json['nip_bidan']).isNotEmpty ? asString(json['nip_bidan']) : null,
    );
  }

  bool get isMenunggu => statusValidasi == 'Menunggu';
  bool get isDisetujui => statusValidasi == 'Disetujui';
  bool get isDitolak => statusValidasi == 'Ditolak';

  Color get statusColor => switch (statusValidasi) {
        'Disetujui' => const Color(0xFF198754),
        'Ditolak' => const Color(0xFFDC3545),
        _ => const Color(0xFFFFC107),
      };

  Color get statusBgColor => switch (statusValidasi) {
        'Disetujui' => const Color(0xFFD1E7DD),
        'Ditolak' => const Color(0xFFF8D7DA),
        _ => const Color(0xFFFFF3CD),
      };
}
