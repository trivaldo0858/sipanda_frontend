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
    final dateOnly = tglKegiatan.split('T').first;
    final parts = dateOnly.split('-');
    if (parts.length == 3) {
      final timeMatch = RegExp(r'(?:T|\s)(\d{2}):(\d{2})').firstMatch(tglKegiatan);
      final hour = timeMatch != null ? int.parse(timeMatch.group(1)!) : 0;
      final minute = timeMatch != null ? int.parse(timeMatch.group(2)!) : 0;
      return DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
        hour,
        minute,
      );
    }
    try {
      return DateTime.parse(tglKegiatan);
    } catch (_) {
      return DateTime.now();
    }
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
