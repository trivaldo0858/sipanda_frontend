// lib/features/auth/services/auth_service.dart

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/constants/api_constants.dart';
import '../models/auth_model.dart';

class AuthService {
  final Dio _dio;

  AuthService({Dio? dio}) : _dio = dio ?? ApiClient.instance.dio;

  // ── GET LIST POSYANDU ─────────────────────────────────
  Future<List<PosyanduItem>> getPosyanduList() async {
    try {
      final res = await _dio.get(ApiConstants.posyanduList);
      final response = _asMap(res.data);
      final payload = response['data'] ?? response['posyandu'];
      final records = res.data is List
          ? res.data
          : payload is Map
          ? payload['data'] ?? payload['posyandu']
          : payload;
      if (records is! List) {
        throw const FormatException(
          'Format daftar Posyandu dari server tidak valid.',
        );
      }
      return records
          .map((item) => PosyanduItem.fromJson(_asMap(item)))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    return <String, dynamic>{};
  }

  Future<AuthUser> loginKader({
    required int idPosyandu,
    required String passwordKader,
  }) async {
    try {
      final res = await _dio.post(
        ApiConstants.loginKader,
        data: {'id_posyandu': idPosyandu, 'password': passwordKader},
      );

      final body = _asMap(res.data);
      final payload = _asMap(body['data']).isNotEmpty ? _asMap(body['data']) : body;
      if (payload.isEmpty) {
        throw const FormatException('Respons login Posyandu tidak valid.');
      }
      final user = AuthUser.fromLoginResponse(payload, defaultRole: 'Posyandu');

      await _saveSession(user);
      return user;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  // ── LOGIN BIDAN ───────────────────────────────────────
  Future<AuthUser> loginBidan({
    required String username,
    required String password,
  }) async {
    try {
      final res = await _dio.post(
        ApiConstants.loginBidan,
        data: {'username': username, 'password': password},
      );
      final body = _asMap(res.data);
      final payload = _asMap(body['data']).isNotEmpty ? _asMap(body['data']) : body;
      if (payload.isEmpty) {
        throw const FormatException('Respons login Bidan tidak valid.');
      }
      final user = AuthUser.fromLoginResponse(payload, defaultRole: 'Bidan');
      await _saveSession(user);
      return user;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  // ── LOGIN ORANG TUA ───────────────────────────────────
  Future<AuthUser> loginOrangTua({
    required String nikAnak,
    required String tglLahir,
  }) async {
    try {
      final res = await _dio.post(
        ApiConstants.loginOrangTua,
        data: {
          'nik_anak': nikAnak,
          'tgl_lahir': _formatBirthDateForApi(tglLahir),
        },
      );
      final response = _asMap(res.data);
      final data = {...response, ..._asMap(response['data'])};
      if (data.isEmpty) {
        throw const FormatException('Respons login Orang Tua tidak valid.');
      }
      final user = AuthUser.fromOrangTuaResponse(data);
      await _saveSession(user);
      return user;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on FormatException catch (e) {
      throw ApiException(message: e.message);
    }
  }

  // ── LOGOUT ────────────────────────────────────────────
  Future<void> logout() async {
    try {
      await _dio.post(ApiConstants.logout);
    } catch (_) {
    } finally {
      await clearSession();
    }
  }

  /// Menghapus seluruh data sesi lokal tanpa memanggil API.
  Future<void> clearSession() => _clearSession();

  // ── CEK SESSION ───────────────────────────────────────
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    return token != null && token.isNotEmpty;
  }

  Future<String?> getSavedRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_role');
  }

  // ── LOAD USER DARI SESSION ────────────────────────────
  Future<AuthUser?> loadUserFromSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null || token.isEmpty) return null;

    return AuthUser(
      idUser: prefs.getInt('auth_user_id'),
      role: prefs.getString('auth_role') ?? '',
      token: token,
      namaBidan: prefs.getString('auth_nama_bidan'),
      namaKader: prefs.getString('auth_nama_kader'),
      namaIbu: prefs.getString('auth_nama_ibu'),
      namaAyah: prefs.getString('auth_nama_ayah'),
      alamat: prefs.getString('auth_alamat'),
      nikAnak: prefs.getString('auth_nik_anak'),
      namaAnak: prefs.getString('auth_nama_anak'),
      tglLahirAnak: prefs.getString('auth_tgl_lahir_anak'),
      jenisKelaminAnak: prefs.getString('auth_jenis_kelamin_anak'),
      umurBulanAnak: prefs.getInt('auth_umur_bulan_anak'),
      umurFormatAnak: prefs.getString('auth_umur_format_anak'),
      idPosyandu: prefs.getInt('auth_posyandu_id'),
      namaPosyandu: prefs.getString('auth_nama_posyandu'),
    );
  }

  // ── PRIVATE: Simpan session ───────────────────────────

  Future<void> _saveSession(AuthUser user) async {
    final prefs = await SharedPreferences.getInstance();

    final token = user.token;
    if (token == null || token.isEmpty) {
      throw const FormatException('Token autentikasi tidak tersedia.');
    }

    // Bersihkan data profil dari sesi sebelumnya.
    await prefs.remove('auth_nama_bidan');
    await prefs.remove('auth_nama_kader');
    await prefs.remove('auth_nama_ibu');
    await prefs.remove('auth_nama_ayah');
    await prefs.remove('auth_nik_ortu');
    await prefs.remove('auth_alamat');
    await prefs.remove('auth_nik_anak');
    await prefs.remove('auth_nama_anak');
    await prefs.remove('auth_tgl_lahir_anak');
    await prefs.remove('auth_jenis_kelamin_anak');
    await prefs.remove('auth_umur_bulan_anak');
    await prefs.remove('auth_umur_format_anak');
    await prefs.remove('auth_posyandu_id');
    await prefs.remove('auth_nama_posyandu');

    // Simpan data sesi baru.
    await prefs.setString('auth_token', token);
    await prefs.setString('auth_role', user.role);
    await prefs.remove('auth_user_id');
    if (user.idUser != null) {
      await prefs.setInt('auth_user_id', user.idUser!);
    }

    // Simpan profil sesuai data yang tersedia.
    if (user.namaBidan != null) {
      await prefs.setString('auth_nama_bidan', user.namaBidan!);
    }

    if (user.namaKader != null) {
      await prefs.setString('auth_nama_kader', user.namaKader!);
    }

    if (user.namaIbu != null) {
      await prefs.setString('auth_nama_ibu', user.namaIbu!);
    }

    if (user.namaAyah != null) {
      await prefs.setString('auth_nama_ayah', user.namaAyah!);
    }

    if (user.alamat != null) {
      await prefs.setString('auth_alamat', user.alamat!);
    }

    if (user.nikAnak != null) {
      await prefs.setString('auth_nik_anak', user.nikAnak!);
    }

    if (user.namaAnak != null) {
      await prefs.setString('auth_nama_anak', user.namaAnak!);
    }

    if (user.tglLahirAnak != null) {
      await prefs.setString('auth_tgl_lahir_anak', user.tglLahirAnak!);
    }

    if (user.jenisKelaminAnak != null) {
      await prefs.setString('auth_jenis_kelamin_anak', user.jenisKelaminAnak!);
    }

    if (user.umurBulanAnak != null) {
      await prefs.setInt('auth_umur_bulan_anak', user.umurBulanAnak!);
    }

    if (user.umurFormatAnak != null) {
      await prefs.setString('auth_umur_format_anak', user.umurFormatAnak!);
    }

    if (user.idPosyandu != null) {
      await prefs.setInt('auth_posyandu_id', user.idPosyandu!);
    }

    if (user.namaPosyandu != null) {
      await prefs.setString('auth_nama_posyandu', user.namaPosyandu!);
    }
  }

  // ── PRIVATE: Hapus session ────────────────────────────
  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('auth_role');
    await prefs.remove('auth_user_id');
    await prefs.remove('auth_nama_bidan');
    await prefs.remove('auth_nama_kader');
    await prefs.remove('auth_nama_ibu');
    await prefs.remove('auth_nama_ayah');
    await prefs.remove('auth_nik_ortu');
    await prefs.remove('auth_alamat');
    await prefs.remove('auth_nik_anak');
    await prefs.remove('auth_nama_anak');
    await prefs.remove('auth_tgl_lahir_anak');
    await prefs.remove('auth_jenis_kelamin_anak');
    await prefs.remove('auth_umur_bulan_anak');
    await prefs.remove('auth_umur_format_anak');
    await prefs.remove('auth_posyandu_id');
    await prefs.remove('auth_nama_posyandu');
  }

  String _formatBirthDateForApi(String value) {
    final normalized = value.trim();
    final displayDate = RegExp(
      r'^(\d{2})/(\d{2})/(\d{4})$',
    ).firstMatch(normalized);
    if (displayDate != null) {
      return '${displayDate.group(3)}-${displayDate.group(2)}-${displayDate.group(1)}';
    }

    final date = DateTime.tryParse(normalized);
    if (date == null) {
      throw const FormatException('Format tanggal lahir tidak valid.');
    }
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
