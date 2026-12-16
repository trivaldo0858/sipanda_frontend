// lib/features/dashboard/models/dashboard_model.dart

// ── Dashboard Kader ───────────────────────────────────────
class DashboardKader {
  final int totalBalita;
  final int pemeriksaanBulanIni;
  final JadwalTerdekat? jadwalTerdekat;
  final List<AktivitasTerbaru> aktivitasTerbaru;
  final String namaPosyandu;

  DashboardKader({
    required this.totalBalita,
    required this.pemeriksaanBulanIni,
    this.jadwalTerdekat,
    required this.aktivitasTerbaru,
    required this.namaPosyandu,
  });

  factory DashboardKader.fromJson(Map<String, dynamic> json) {
    final jadwal = json['jadwal_terdekat'];
    return DashboardKader(
      totalBalita: json['total_balita'] as int? ?? 0,
      pemeriksaanBulanIni: json['pemeriksaan_bulan_ini'] as int? ?? 0,
      namaPosyandu: json['nama_posyandu'] as String? ?? '',
      jadwalTerdekat: jadwal != null ? JadwalTerdekat.fromJson(jadwal) : null,
      aktivitasTerbaru: (json['aktivitas_terbaru'] as List? ?? [])
          .map((e) => AktivitasTerbaru.fromJson(e))
          .toList(),
    );
  }
}

class JadwalTerdekat {
  final int idJadwal;
  final String tglKegiatan;
  final String lokasi;
  final String? agenda;

  JadwalTerdekat({
    required this.idJadwal,
    required this.tglKegiatan,
    required this.lokasi,
    this.agenda,
  });

  factory JadwalTerdekat.fromJson(Map<String, dynamic> json) => JadwalTerdekat(
    idJadwal: json['id_jadwal'] as int,
    tglKegiatan: json['tgl_kegiatan'] as String,
    lokasi: json['lokasi'] as String,
    agenda: json['agenda'] as String?,
  );
}

class AktivitasTerbaru {
  final String nikAnak;
  final String namaAnak;
  final String tglPeriksa;
  final double? beratBadan;
  final double? tinggiBadan;
  final String statusValidasi;

  AktivitasTerbaru({
    required this.nikAnak,
    required this.namaAnak,
    required this.tglPeriksa,
    this.beratBadan,
    this.tinggiBadan,
    required this.statusValidasi,
  });

  factory AktivitasTerbaru.fromJson(Map<String, dynamic> json) =>
      AktivitasTerbaru(
        nikAnak: json['nik_anak'] as String,
        namaAnak: json['nama_anak'] as String,
        tglPeriksa: json['tgl_periksa'] as String,
        beratBadan: (json['berat_badan'] as num?)?.toDouble(),
        tinggiBadan: (json['tinggi_badan'] as num?)?.toDouble(),
        statusValidasi: json['status_validasi'] as String? ?? 'Menunggu',
      );
}

// ── Dashboard Bidan ───────────────────────────────────────
class DashboardBidan {
  final int balitaPerluImunisasi;
  final int imunisasiBulanIni;
  final int pemeriksaanMenungguValidasi;
  final List<AktivitasImunisasi> aktivitasImunisasi;
  final int totalPosyandu;
  final int totalAnak;
  final int totalPemeriksaan;
  final int totalImunisasi;
  final List<AktivitasBidan> aktivitasTerbaru;

  DashboardBidan({
    required this.balitaPerluImunisasi,
    required this.imunisasiBulanIni,
    required this.pemeriksaanMenungguValidasi,
    required this.aktivitasImunisasi,
    this.totalPosyandu = 0,
    this.totalAnak = 0,
    this.totalPemeriksaan = 0,
    this.totalImunisasi = 0,
    this.aktivitasTerbaru = const [],
  });

  factory DashboardBidan.fromJson(Map<String, dynamic> json) => DashboardBidan(
    balitaPerluImunisasi: json['balita_perlu_imunisasi'] as int? ?? 0,
    imunisasiBulanIni: json['imunisasi_bulan_ini'] as int? ?? 0,
    pemeriksaanMenungguValidasi:
        json['pemeriksaan_menunggu_validasi'] as int? ?? 0,
    aktivitasImunisasi: (json['aktivitas_imunisasi'] as List? ?? [])
        .map((e) => AktivitasImunisasi.fromJson(e))
        .toList(),
    totalPosyandu: json['total_posyandu'] as int? ?? 0,
    totalAnak: json['total_anak_binaan'] as int? ?? 0,
    totalPemeriksaan: json['total_pemeriksaan_binaan'] as int? ?? 0,
    totalImunisasi: json['total_imunisasi_binaan'] as int? ?? 0,
    aktivitasTerbaru: (json['aktivitas_terbaru'] as List? ?? [])
        .map((e) => AktivitasBidan.fromJson(e))
        .toList(),
  );
}

/// Aktivitas gabungan pemeriksaan & imunisasi (selaras dashboard web Bidan).
class AktivitasBidan {
  final String jenis;
  final String? nikAnak;
  final String namaAnak;
  final String keterangan;
  final String lokasi;
  final String? tanggal;

  AktivitasBidan({
    required this.jenis,
    this.nikAnak,
    required this.namaAnak,
    required this.keterangan,
    required this.lokasi,
    this.tanggal,
  });

  factory AktivitasBidan.fromJson(Map<String, dynamic> json) => AktivitasBidan(
    jenis: json['jenis'] as String? ?? '-',
    nikAnak: json['nik_anak'] as String?,
    namaAnak: json['nama_anak'] as String? ?? '-',
    keterangan: json['keterangan'] as String? ?? '-',
    lokasi: json['lokasi'] as String? ?? '-',
    tanggal: json['tanggal'] as String?,
  );

  bool get isPemeriksaan => jenis == 'Pemeriksaan';
}

class AktivitasImunisasi {
  final String nikAnak;
  final String namaAnak;
  final String namaVaksin;
  final String tglPemberian;

  AktivitasImunisasi({
    required this.nikAnak,
    required this.namaAnak,
    required this.namaVaksin,
    required this.tglPemberian,
  });

  factory AktivitasImunisasi.fromJson(Map<String, dynamic> json) =>
      AktivitasImunisasi(
        nikAnak: json['nik_anak'] as String,
        namaAnak: json['nama_anak'] as String,
        namaVaksin: json['nama_vaksin'] as String,
        tglPemberian: json['tgl_pemberian'] as String,
      );
}

// ── Dashboard Orang Tua ───────────────────────────────────
class DashboardOrtu {
  final List<InfoAnak> daftarAnak;
  final JadwalTerdekat? jadwalTerdekat;
  final PrediksiStunting? prediksiStunting;
  final List<KalenderKegiatan> kalenderKegiatan;

  DashboardOrtu({
    required this.daftarAnak,
    this.jadwalTerdekat,
    this.prediksiStunting,
    this.kalenderKegiatan = const [],
  });

  factory DashboardOrtu.fromJson(Map<String, dynamic> json) => DashboardOrtu(
    daftarAnak: (json['daftar_anak'] as List? ?? [])
        .map((e) => InfoAnak.fromJson(e))
        .toList(),
    jadwalTerdekat: json['jadwal_terdekat'] != null
        ? JadwalTerdekat.fromJson(json['jadwal_terdekat'])
        : null,
    prediksiStunting: json['prediksi_stunting'] != null
        ? PrediksiStunting.fromJson(json['prediksi_stunting'])
        : null,
    kalenderKegiatan: (json['kalender_kegiatan'] as List? ?? [])
        .map((e) => KalenderKegiatan.fromJson(e))
        .toList(),
  );
}

class PrediksiStunting {
  final String status;
  final String? reason;
  final String? mode;
  final String? message;
  final String? prediction;
  final String? tanggalPemeriksaanTerakhir;
  final Map<String, double> probabilities;

  PrediksiStunting({
    required this.status,
    this.reason,
    this.mode,
    this.message,
    this.prediction,
    this.tanggalPemeriksaanTerakhir,
    this.probabilities = const {},
  });

  factory PrediksiStunting.fromJson(Map<String, dynamic> json) {
    final rawProbabilities = json['probabilities'] as Map?;
    final probabilities = <String, double>{};

    rawProbabilities?.forEach((key, value) {
      if (value is num) {
        probabilities[key.toString()] = value.toDouble();
      }
    });

    return PrediksiStunting(
      status: json['status'] as String? ?? 'unavailable',
      reason: json['reason'] as String?,
      mode: json['mode'] as String?,
      message: json['message'] as String?,
      prediction: json['prediction'] as String?,
      tanggalPemeriksaanTerakhir:
          json['tanggal_pemeriksaan_terakhir'] as String?,
      probabilities: probabilities,
    );
  }
}

class KalenderKegiatan {
  final String tanggal;
  final String jenis;
  final String nama;
  final String? waktu;
  final String? lokasi;
  final String? keterangan;

  KalenderKegiatan({
    required this.tanggal,
    required this.jenis,
    required this.nama,
    this.waktu,
    this.lokasi,
    this.keterangan,
  });

  factory KalenderKegiatan.fromJson(Map<String, dynamic> json) =>
      KalenderKegiatan(
        tanggal: json['tanggal'] as String,
        jenis: json['jenis'] as String? ?? 'Posyandu',
        nama: json['nama'] as String? ?? 'Kegiatan Posyandu',
        waktu: json['waktu'] as String?,
        lokasi: json['lokasi'] as String?,
        keterangan: json['keterangan'] as String?,
      );
}

class InfoAnak {
  final String nikAnak;
  final String namaAnak;
  final String tglLahir;
  final String jenisKelamin;
  final String? fotoUrl;
  final int umurBulan;
  final double? beratTerakhir;
  final double? tinggiTerakhir;
  final double? lingkarTerakhir;

  InfoAnak({
    required this.nikAnak,
    required this.namaAnak,
    required this.tglLahir,
    required this.jenisKelamin,
    this.fotoUrl,
    required this.umurBulan,
    this.beratTerakhir,
    this.tinggiTerakhir,
    this.lingkarTerakhir,
  });

  factory InfoAnak.fromJson(Map<String, dynamic> json) => InfoAnak(
    nikAnak: json['nik_anak'] as String,
    namaAnak: json['nama_anak'] as String,
    tglLahir: json['tgl_lahir'] as String,
    jenisKelamin: json['jenis_kelamin'] as String,
    fotoUrl: json['foto_url'] as String?,
    umurBulan: json['umur_bulan'] as int? ?? 0,
    beratTerakhir: (json['berat_terakhir'] as num?)?.toDouble(),
    tinggiTerakhir: (json["tinggi_terakhir"] as num?)?.toDouble(),
    lingkarTerakhir: (json["lingkar_terakhir"] as num?)?.toDouble(),
  );

  String get umurFormat {
    if (umurBulan < 12) return '$umurBulan bulan';
    final tahun = umurBulan ~/ 12;
    final bulan = umurBulan % 12;
    return bulan == 0 ? '$tahun tahun' : '$tahun tahun $bulan bulan';
  }
}
