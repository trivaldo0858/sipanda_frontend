// lib/features/jadwal/models/jadwal_model.dart

class JadwalModel {
  final int idJadwal;
  final int? idPosyandu;
  final String tglKegiatan;
  final String lokasi;
  final String? agenda;
  final String? namaPosyandu;
  final String? namaBidan;

  JadwalModel({
    required this.idJadwal,
    this.idPosyandu,
    required this.tglKegiatan,
    required this.lokasi,
    this.agenda,
    this.namaPosyandu,
    this.namaBidan,
  });

  factory JadwalModel.fromJson(Map<String, dynamic> json) {
    int? asInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '');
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

    final posyandu = asMap(json['posyandu']);
    final bidan = asMap(json['bidan']);

    return JadwalModel(
      idJadwal: asInt(json['id_jadwal']) ?? 0,
      idPosyandu: asInt(json['id_posyandu']),
      tglKegiatan: asString(json['tgl_kegiatan']),
      lokasi: asString(json['lokasi']),
      agenda: asString(json['agenda']).isNotEmpty ? asString(json['agenda']) : null,
      namaPosyandu: asString(posyandu?['nama_posyandu']).isNotEmpty ? asString(posyandu?['nama_posyandu']) : null,
      namaBidan: asString(json['nama_bidan']).isNotEmpty
          ? asString(json['nama_bidan'])
          : (asString(bidan?['nama_bidan']).isNotEmpty ? asString(bidan?['nama_bidan']) : null),
    );
  }

  DateTime get tglDateTime {
    final raw = tglKegiatan.trim();
    final parsed = DateTime.tryParse(raw);
    if (parsed != null) {
      final local = parsed.toLocal();
      final hasClock = RegExp(r'(?:T|\s)\d{2}:\d{2}').hasMatch(raw);
      final isUtcMidnight = parsed.isUtc && local.hour == 0 && local.minute == 0 && local.second == 0;
      if (!hasClock || isUtcMidnight) {
        return DateTime(local.year, local.month, local.day);
      }
      return DateTime(local.year, local.month, local.day, local.hour, local.minute);
    }

    final dateOnly = raw.split('T').first;
    final parts = dateOnly.split('-');
    if (parts.length == 3) {
      final year = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final day = int.tryParse(parts[2]);
      if (year != null && month != null && day != null) {
        return DateTime(year, month, day);
      }
    }
    return DateTime.now();
  }

  bool get isUpcoming {
    final now = DateTime.now();
    if (RegExp(r'(?:T|\s)\d{2}:\d{2}').hasMatch(tglKegiatan)) {
      return !tglDateTime.isBefore(now);
    }
    return !_calendarDate(tglDateTime).isBefore(_calendarDate(now));
  }

  bool get isPast {
    final now = DateTime.now();
    if (RegExp(r'(?:T|\s)\d{2}:\d{2}').hasMatch(tglKegiatan)) {
      return tglDateTime.isBefore(now);
    }
    return _calendarDate(tglDateTime).isBefore(_calendarDate(now));
  }

  DateTime _calendarDate(DateTime date) => DateTime(date.year, date.month, date.day);
}
