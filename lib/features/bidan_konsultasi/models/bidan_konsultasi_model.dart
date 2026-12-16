// lib/features/bidan_konsultasi/models/bidan_konsultasi_model.dart

/// Permintaan konsultasi Live Chat dari Orang Tua.
class BidanKonsultasi {
  final int id;
  final String nikAnak;
  final String namaAnak;
  final String status;
  final String? dimintaAt;
  final String? diterimaAt;
  final String? selesaiAt;

  BidanKonsultasi({
    required this.id,
    required this.nikAnak,
    required this.namaAnak,
    required this.status,
    this.dimintaAt,
    this.diterimaAt,
    this.selesaiAt,
  });

  factory BidanKonsultasi.fromJson(Map<String, dynamic> json) =>
      BidanKonsultasi(
        id: json['id'] as int? ?? 0,
        nikAnak: json['nik_anak'] as String? ?? '-',
        namaAnak: json['nama_anak'] as String? ?? '-',
        status: json['status'] as String? ?? 'menunggu',
        dimintaAt: json['diminta_at'] as String?,
        diterimaAt: json['diterima_at'] as String?,
        selesaiAt: json['selesai_at'] as String?,
      );

  bool get isAktif => status == 'sedang_dilayani';
}

/// Lampiran pada pesan konsultasi.
class KonsultasiLampiran {
  final int id;
  final String namaAsli;
  final String? mimeType;
  final String? url;
  final int? ukuran;

  KonsultasiLampiran({
    required this.id,
    required this.namaAsli,
    this.mimeType,
    this.url,
    this.ukuran,
  });

  factory KonsultasiLampiran.fromJson(Map<String, dynamic> json) =>
      KonsultasiLampiran(
        id: json['id'] as int? ?? 0,
        namaAsli: json['nama_asli'] as String? ?? 'Lampiran',
        mimeType: json['mime_type'] as String?,
        url: json['url'] as String?,
        ukuran: json['ukuran'] as int?,
      );

  bool get isImage =>
      (mimeType ?? '').startsWith('image/') && (url ?? '').isNotEmpty;
}

/// Satu pesan pada percakapan konsultasi.
class KonsultasiPesan {
  final int id;
  final String pengirim;
  final String? isi;
  final String tipePesan;
  final String? createdAt;
  final List<KonsultasiLampiran> lampiran;

  KonsultasiPesan({
    required this.id,
    required this.pengirim,
    this.isi,
    this.tipePesan = 'text',
    this.createdAt,
    this.lampiran = const [],
  });

  factory KonsultasiPesan.fromJson(Map<String, dynamic> json) =>
      KonsultasiPesan(
        id: json['id'] as int? ?? 0,
        pengirim: json['pengirim'] as String? ?? 'bidan',
        isi: json['isi'] as String?,
        tipePesan: json['tipe_pesan'] as String? ?? 'text',
        createdAt: json['created_at'] as String?,
        lampiran: (json['lampiran'] as List? ?? [])
            .map((e) => KonsultasiLampiran.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  bool get isBidan => pengirim == 'bidan';

  bool get hasText => (isi ?? '').trim().isNotEmpty;
}

/// Detail konsultasi + data anak + riwayat pemeriksaan.
class BidanKonsultasiDetail {
  final BidanKonsultasi konsultasi;
  final Map<String, dynamic> anak;
  final Map<String, dynamic>? pemeriksaanTerakhir;
  final List<Map<String, dynamic>> riwayatPemeriksaan;
  final Map<String, dynamic> prediksi;
  final List<KonsultasiPesan> messages;

  BidanKonsultasiDetail({
    required this.konsultasi,
    required this.anak,
    this.pemeriksaanTerakhir,
    this.riwayatPemeriksaan = const [],
    this.prediksi = const {},
    this.messages = const [],
  });

  factory BidanKonsultasiDetail.fromJson(Map<String, dynamic> json) =>
      BidanKonsultasiDetail(
        konsultasi: BidanKonsultasi.fromJson(
          json['konsultasi'] as Map<String, dynamic>? ?? {},
        ),
        anak: json['anak'] as Map<String, dynamic>? ?? {},
        pemeriksaanTerakhir:
            json['pemeriksaan_terakhir'] as Map<String, dynamic>?,
        riwayatPemeriksaan: (json['riwayat_pemeriksaan'] as List? ?? [])
            .map((e) => e as Map<String, dynamic>)
            .toList(),
        prediksi: json['prediksi'] as Map<String, dynamic>? ?? {},
        messages: (json['messages'] as List? ?? [])
            .map((e) => KonsultasiPesan.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  String get namaAnak => anak['nama_anak'] as String? ?? '-';
  String get nikAnak => anak['nik_anak'] as String? ?? '-';
  String get jenisKelamin => anak['jenis_kelamin'] as String? ?? '-';
  String get umurFormat => anak['umur_format'] as String? ?? '-';
  String get namaPosyandu => anak['nama_posyandu'] as String? ?? '-';

  String get prediksiLabel => prediksi['label'] as String? ?? 'Belum tersedia';

  bool get prediksiTersedia => prediksi['tersedia'] == true;
}
