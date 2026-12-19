// lib/features/anak/models/anak_model.dart

class AnakModel {
  final String nikAnak;
  final int idPosyandu;
  final String namaAnak;
  final String tglLahir;
  final String jenisKelamin;
  final String namaAyah;
  final String? namaIbu;
  final String? noTelp;
  final String? alamat;
  final int? umurBulan;
  final String? umurFormat;
  final String? namaPosyandu;
  final String? alamatPosyandu;

  AnakModel({
    required this.nikAnak,
    required this.idPosyandu,
    required this.namaAnak,
    required this.tglLahir,
    required this.jenisKelamin,
    required this.namaAyah,
    this.namaIbu,
    this.noTelp,
    this.alamat,
    this.umurBulan,
    this.umurFormat,
    this.namaPosyandu,
    this.alamatPosyandu,
  });

  factory AnakModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? asMap(dynamic v) {
      if (v is Map<String, dynamic>) return v;
      if (v is Map) return v.map((k, val) => MapEntry(k.toString(), val));
      return null;
    }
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

    final orangTua = asMap(json['orang_tua']);
    final posyandu = asMap(json['posyandu']);

    return AnakModel(
      nikAnak: asString(json['nik_anak']),
      idPosyandu: asInt(json['id_posyandu']) ?? 0,
      namaAnak: asString(json['nama_anak']),
      tglLahir: asString(json['tgl_lahir']),
      jenisKelamin: asString(json['jenis_kelamin'], fallback: 'L'),
      namaAyah: asString(json['nama_ayah']),
      namaIbu: asString(json['nama_ibu']).isNotEmpty
          ? asString(json['nama_ibu'])
          : asString(orangTua?['nama_ibu']).isNotEmpty
              ? asString(orangTua?['nama_ibu'])
              : null,
      noTelp: asString(orangTua?['no_telp']).isNotEmpty ? asString(orangTua?['no_telp']) : null,
      alamat: asString(json['alamat']).isNotEmpty
          ? asString(json['alamat'])
          : asString(orangTua?['alamat']),
      umurBulan: asInt(json['umur_bulan']),
      umurFormat: asString(json['umur_format']).isNotEmpty ? asString(json['umur_format']) : null,
      namaPosyandu: asString(posyandu?['nama_posyandu']).isNotEmpty ? asString(posyandu?['nama_posyandu']) : null,
      alamatPosyandu: asString(posyandu?['alamat']).isNotEmpty ? asString(posyandu?['alamat']) : null,
    );
  }

  bool get isLakiLaki => jenisKelamin == 'L';

  String get jenisKelaminLabel => isLakiLaki ? 'Laki-laki' : 'Perempuan';
}
