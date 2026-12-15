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
    final parsedId = _parseInt(id);
    if (parsedId == null) {
      throw const FormatException('ID Posyandu tidak valid.');
    }
    if (nama is! String || nama.trim().isEmpty) {
      throw const FormatException('Nama Posyandu tidak tersedia.');
    }
    return PosyanduItem(
      idPosyandu: parsedId,
      namaPosyandu: nama,
      desaKelurahan: json['desa_kelurahan'] as String? ?? '',
      kecamatan: json['kecamatan'] as String? ?? '',
      kabupatenKota: json['kabupaten_kota'] as String? ?? '',
    );
  }
}

// ── Model User yang sedang login ──────────────────────────
class AuthUser {
  final int? idUser;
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
    final user = _asJsonMap(data['user']) ?? data;
    final profil =
        _asJsonMap(user['profil']) ?? _asJsonMap(data['profil']) ?? user;
    final posyandu =
        _asJsonMap(user['posyandu_aktif'] ?? user['posyandu']) ??
        _asJsonMap(data['posyandu_aktif'] ?? data['posyandu']);

    return AuthUser(
      idUser: _firstInt([
        user['id_user'],
        user['id'],
        data['id_user'],
        data['id'],
      ]),
      role: _firstString([data['role'], user['role']]) ?? defaultRole ?? '',
      token: _firstString([data['token'], user['token']]),
      username: _firstString([user['username'], data['username']]),

      // Profil Bidan
      nip: _firstString([profil['nip'], user['nip'], data['nip']]),
      namaBidan: _firstString([
        profil['nama_bidan'],
        user['nama_bidan'],
        data['nama_bidan'],
      ]),
      noTelp: _firstString([
        profil['no_telp'],
        user['no_telp'],
        data['no_telp'],
      ]),

      // Profil Kader
      namaKader: _firstString([
        profil['nama'],
        profil['nama_kader'],
        user['nama_kader'],
        data['nama_kader'],
      ]),

      // Data Posyandu
      idPosyandu: _parseInt(posyandu?['id_posyandu'] ?? posyandu?['id']),
      namaPosyandu: _firstString([
        posyandu?['nama_posyandu'],
        posyandu?['nama'],
      ]),
    );
  }

  /// Parse dari response login OrangTua
  factory AuthUser.fromOrangTuaResponse(Map<String, dynamic> data) {
    final user = _asJsonMap(data['user']);
    final orangTua =
        _asJsonMap(data['orang_tua']) ??
        _asJsonMap(user?['orang_tua']) ??
        _asJsonMap(data['profil']) ??
        _asJsonMap(user?['profil']) ??
        user;
    final anakLogin =
        _asJsonMap(data['anak_login']) ??
        _asJsonMap(data['anak']) ??
        _asJsonMap(user?['anak_login']) ??
        _asJsonMap(user?['anak']);
    final profil = _asJsonMap(data['profil']) ?? orangTua;
    final posyandu =
        _asJsonMap(data['posyandu']) ??
        _asJsonMap(user?['posyandu']) ??
        _asJsonMap(anakLogin?['posyandu']);

    return AuthUser(
      idUser: _firstInt([
        data['id_user'],
        user?['id_user'],
        user?['id'],
        orangTua?['id_user'],
        orangTua?['id'],
      ]),
      role: 'orang_tua',
      token: _firstString([data['token'], user?['token']]),
      username: _firstString([user?['username'], data['username']]),

      // Profil Orang Tua
      namaIbu: _firstString([
        profil?['nama_ibu'],
        orangTua?['nama_ibu'],
        data['nama_ibu'],
      ]),
      alamat: _firstString([
        profil?['alamat'],
        orangTua?['alamat'],
        data['alamat'],
      ]),

      // Data Anak
      namaAyah: _firstString([anakLogin?['nama_ayah'], orangTua?['nama_ayah']]),
      nikAnak: _firstString([
        anakLogin?['nik_anak'],
        user?['nik_anak'],
        data['nik_anak'],
      ]),
      namaAnak: _firstString([
        anakLogin?['nama_anak'],
        user?['nama_anak'],
        data['nama_anak'],
      ]),
      tglLahirAnak: _firstString([
        anakLogin?['tgl_lahir'],
        anakLogin?['tgl_lahir_anak'],
        anakLogin?['tanggal_lahir'],
        user?['tgl_lahir'],
        data['tgl_lahir'],
        data['tanggal_lahir'],
      ]),
      jenisKelaminAnak: _firstString([
        anakLogin?['jenis_kelamin'],
        anakLogin?['jenis_kelamin_anak'],
      ]),
      umurBulanAnak: _parseInt(anakLogin?['umur_bulan']),
      umurFormatAnak: _firstString([anakLogin?['umur_format']]),
      idPosyandu: _parseInt(
        posyandu?['id_posyandu'] ??
            anakLogin?['id_posyandu'] ??
            user?['id_posyandu'],
      ),
      namaPosyandu: _firstString([
        posyandu?['nama_posyandu'],
        anakLogin?['nama_posyandu'],
        user?['nama_posyandu'],
      ]),
    );
  }
}

Map<String, dynamic>? _asJsonMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return null;
}

int? _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num && value == value.roundToDouble()) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

int? _firstInt(Iterable<dynamic> values) {
  for (final value in values) {
    final parsed = _parseInt(value);
    if (parsed != null) return parsed;
  }
  return null;
}

String? _firstString(Iterable<dynamic> values) {
  for (final value in values) {
    if (value == null) continue;
    final text = value.toString();
    if (text.trim().isNotEmpty) return text;
  }
  return null;
}
