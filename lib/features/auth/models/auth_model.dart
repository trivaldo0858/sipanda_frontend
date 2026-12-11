// lib/features/auth/models/auth_model.dart

// ── Model Posyandu (untuk dropdown login Kader) ───────────
class PosyanduItem {
  final int idPosyandu;
  final String namaPosyandu;
  final String desaKelurahan;
  final String kecamatan;
  final String kabupatenKota;

  PosyanduItem({
    required this.idPosyandu,
    required this.namaPosyandu,
    required this.desaKelurahan,
    required this.kecamatan,
    required this.kabupatenKota,
  });

  factory PosyanduItem.fromJson(Map<String, dynamic> json) {
    final id = json['id_posyandu'] ?? json['id'];
    final nama = json['nama_posyandu'] ?? json['nama'];
    if (id is! num && int.tryParse('$id') == null) {
      throw const FormatException('ID Posyandu tidak valid.');
    }
    if (nama is! String || nama.trim().isEmpty) {
      throw const FormatException('Nama Posyandu tidak tersedia.');
    }
    return PosyanduItem(
      idPosyandu: id is num ? id.toInt() : int.parse('$id'),
      namaPosyandu: nama,
      desaKelurahan: json['desa_kelurahan'] as String? ?? '',
      kecamatan: json['kecamatan'] as String? ?? '',
      kabupatenKota: json['kabupaten_kota'] as String? ?? '',
    );
  }
}

// ── Model User yang sedang login ──────────────────────────
class AuthUser {
  final int idUser;
  final String role;
  final String? token;
  final String? username;

  // Profil Bidan
  final String? nip;
  final String? namaBidan;
  final String? noTelp;

  // Profil Kader
  final String? namaKader;

  // Profil OrangTua
  final String? namaAyah;
  final String? namaIbu;
  final String? alamat;

  // Anak yang digunakan saat login Orang Tua.
  final String? nikAnak;
  final String? namaAnak;
  final String? tglLahirAnak;
  final String? jenisKelaminAnak;
  final int? umurBulanAnak;
  final String? umurFormatAnak;

  // Posyandu
  final int? idPosyandu;
  final String? namaPosyandu;

  AuthUser({
    required this.idUser,
    required this.role,
    this.token,
    this.username,
    this.nip,
    this.namaBidan,
    this.noTelp,
    this.namaKader,
    this.namaIbu,
    this.namaAyah,
    this.alamat,
    this.nikAnak,
    this.namaAnak,
    this.tglLahirAnak,
    this.jenisKelaminAnak,
    this.umurBulanAnak,
    this.umurFormatAnak,
    this.idPosyandu,
    this.namaPosyandu,
  });

  String get _normalizedRole =>
      role.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');

  bool get isKader =>
      const {'kader', 'posyandu', 'kaderposyandu'}.contains(_normalizedRole);
  bool get isBidan => _normalizedRole == 'bidan';
  bool get isOrangTua => const {'orangtua', 'ortu'}.contains(_normalizedRole);

  String get displayName {
    if (isKader) return namaKader ?? namaPosyandu ?? 'Kader';
    if (isBidan) return namaBidan ?? 'Bidan';
    if (isOrangTua) return namaIbu ?? 'Orang Tua';
    return 'Pengguna';
  }

  /// Parse dari response login Kader dan Bidan
  factory AuthUser.fromLoginResponse(
    Map<String, dynamic> data, {
    String? defaultRole,
  }) {
    final profil = data['profil'] as Map<String, dynamic>?;
    final posyandu =
        (data['posyandu_aktif'] ?? data['posyandu']) as Map<String, dynamic>?;

    return AuthUser(
      idUser: data['id_user'] as int,
      role: (data['role'] as String?)?.trim().isNotEmpty == true
          ? (data['role'] as String).trim()
          : defaultRole ?? '',
      token: data['token'] as String?,
      username: data['username'] as String?,

      // Profil Bidan
      nip: profil?['nip'] as String?,
      namaBidan: profil?['nama_bidan'] as String?,
      noTelp: profil?['no_telp'] as String?,

      // Profil Kader
      namaKader: profil?['nama'] as String? ?? profil?['nama_kader'] as String?,

      // Data Posyandu
      idPosyandu: posyandu?['id_posyandu'] as int?,
      namaPosyandu: posyandu?['nama_posyandu'] as String?,
    );
  }

  /// Parse dari response login OrangTua
  factory AuthUser.fromOrangTuaResponse(Map<String, dynamic> data) {
    final profil = data['profil'] as Map<String, dynamic>?;
    final anakLogin = data['anak_login'] as Map<String, dynamic>?;

    return AuthUser(
      idUser: data['id_user'] as int,
      role: 'OrangTua',
      token: data['token'] as String?,
      username: data['username'] as String?,

      // Profil Orang Tua
      namaIbu: profil?['nama_ibu'] as String?,
      alamat: profil?['alamat'] as String?,

      // Data Anak
      namaAyah: anakLogin?['nama_ayah'] as String?,
      nikAnak: anakLogin?['nik_anak'] as String?,
      namaAnak: anakLogin?['nama_anak'] as String?,
      tglLahirAnak: anakLogin?['tgl_lahir'] as String?,
      jenisKelaminAnak: anakLogin?['jenis_kelamin'] as String?,
      umurBulanAnak: anakLogin?['umur_bulan'] as int?,
      umurFormatAnak: anakLogin?['umur_format'] as String?,
    );
  }
}
