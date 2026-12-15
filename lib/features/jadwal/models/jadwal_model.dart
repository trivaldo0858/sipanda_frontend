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

  factory JadwalModel.fromJson(Map<String, dynamic> json) => JadwalModel(
    idJadwal: json['id_jadwal'] as int,
    idPosyandu: json['id_posyandu'] as int?,
    tglKegiatan: json['tgl_kegiatan'] as String,
    lokasi: json['lokasi'] as String,
    agenda: json['agenda'] as String?,
    namaPosyandu: json['posyandu']?['nama_posyandu'] as String?,
    namaBidan:
        json['nama_bidan'] as String? ??
        json['bidan']?['nama_bidan'] as String?,
  );

  // Format tanggal untuk display
  DateTime get tglDateTime {
    final dateOnly = tglKegiatan.split('T').first;
    final parts = dateOnly.split('-');
    if (parts.length == 3) {
      final timeMatch = RegExp(
        r'(?:T|\s)(\d{2}):(\d{2})',
      ).firstMatch(tglKegiatan);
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
    return DateTime.parse(tglKegiatan);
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

  DateTime _calendarDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
