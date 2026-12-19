// lib/features/notifikasi/models/notifikasi_model.dart

class NotifikasiModel {
  final int idNotifikasi;
  final int idUser;
  final String? nikAnak;
  final String pesan;
  final String tglKirim;
  final String status;
  final String jenisNotif;

  NotifikasiModel({
    required this.idNotifikasi,
    required this.idUser,
    this.nikAnak,
    required this.pesan,
    required this.tglKirim,
    required this.status,
    required this.jenisNotif,
  });

  factory NotifikasiModel.fromJson(Map<String, dynamic> json) {
    int asInt(dynamic v, {int fallback = 0}) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '') ?? fallback;
    }
    String asString(dynamic v, {String fallback = ''}) {
      if (v == null) return fallback;
      final s = v.toString();
      return s.isEmpty ? fallback : s;
    }

    return NotifikasiModel(
      idNotifikasi: asInt(json['id_notifikasi']),
      idUser: asInt(json['id_user']),
      nikAnak: asString(json['nik_anak']).isNotEmpty ? asString(json['nik_anak']) : null,
      pesan: asString(json['pesan']),
      tglKirim: asString(json['tgl_kirim']),
      status: asString(json['status'], fallback: 'Belum Dibaca'),
      jenisNotif: asString(json['jenis_notif'], fallback: 'Umum'),
    );
  }

  bool get isBelumDibaca => status == 'Belum Dibaca';

  String get jenisLabel {
    return switch (jenisNotif) {
      'Posyandu' => 'Jadwal Posyandu',
      'Imunisasi' => 'Imunisasi',
      'Pemeriksaan' => 'Pemeriksaan',
      _ => 'Informasi',
    };
  }
}
