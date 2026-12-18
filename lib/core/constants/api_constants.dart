// lib/core/constants/api_constants.dart

class ApiConstants {
  ApiConstants._();

  // Server produksi (backend Laravel + web SIPANDA).
  static const String _defaultBaseUrl =
      'https://posyandu-in.cicd.my.id/api/v1';

  // Bisa dioverride saat run/build, misalnya untuk backend lokal:
  // --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
  static const String _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    return _defaultBaseUrl;
  }

  // ── Auth ──────────────────────────────────────────────
  static const String loginKader = '/auth/login/posyandu';
  static const String loginBidan = '/auth/login/bidan';
  static const String loginOrangTua = '/auth/login/orang-tua';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String ubahPassword = '/auth/ubah-password';
  static const String ubahPasswordKader = '/auth/ubah-password-posyandu';

  // ── Posyandu (public) ──────────────────────────────────
  static const String posyanduList = '/posyandu/list';
  static String posyanduDetail(int id) => '/posyandu/$id';

  // ── Dashboard ──────────────────────────────────────────
  static const String dashboard = '/dashboard';

  // ── Anak ───────────────────────────────────────────────
  static const String anak = '/anak';
  static String anakDetail(String nik) => '/anak/$nik';
  static String anakUpdate(String nik) => '/anak/$nik';
  static String anakDelete(String nik) => '/anak/$nik';
  static String anakPerkembangan(String nik) => '/anak/$nik/perkembangan';
  static String kms(String nik) => '/anak/$nik/perkembangan';

  // ── Pemeriksaan ────────────────────────────────────────
  static const String pemeriksaan = '/pemeriksaan';
  static String pemeriksaanDetail(int id) => '/pemeriksaan/$id';
  static String pemeriksaanUpdate(int id) => '/pemeriksaan/$id';
  static String pemeriksaanDelete(int id) => '/pemeriksaan/$id';


  // ── Imunisasi ──────────────────────────────────────────
  static const String imunisasi = '/imunisasi';
  static const String imunisasiJenisVaksin = '/imunisasi/jenis-vaksin';
  static String imunisasiDetail(int id) => '/imunisasi/$id';
  static String imunisasiUpdate(int id) => '/imunisasi/$id';
  static String imunisasiDelete(int id) => '/imunisasi/$id';
  static String imunisasiRiwayat(String nik) => '/imunisasi/riwayat/$nik';

  // ── Jadwal Posyandu ────────────────────────────────────
  static const String jadwal = '/jadwal';
  static String jadwalDetail(int id) => '/jadwal/$id';
  static String jadwalUpdate(int id) => '/jadwal/$id';
  static String jadwalDelete(int id) => '/jadwal/$id';

  // ── Notifikasi ─────────────────────────────────────────
  static const String notifikasi = '/notifikasi';
  static const String notifUnreadCount = '/notifikasi/unread-count';
  static const String notifMarkAllRead = '/notifikasi/mark-all-read';
  static String notifRead(int id) => '/notifikasi/$id/read';
  static String notifDelete(int id) => '/notifikasi/$id';

  // ── Laporan ────────────────────────────────────────────
  static const String laporan = '/laporan';
  static String laporanExportPdf(int id) => '/laporan/$id/export-pdf';
  static String laporanExportExcel(int id) => '/laporan/$id/export-excel';

  // ── Bidan ──────────────────────────────────────────────
  static const String bidanPosyandu = '/bidan/posyandu';
  static const String bidanKonsultasi = '/bidan/konsultasi';
  static String bidanKonsultasiDetail(int id) => '/bidan/konsultasi/$id';
  static String bidanKonsultasiAccept(int id) =>
      '/bidan/konsultasi/$id/accept';
  static String bidanKonsultasiSend(int id) => '/bidan/konsultasi/$id/send';
  static String bidanKonsultasiEnd(int id) => '/bidan/konsultasi/$id/end';
  static String bidanKonsultasiMessages(int id) =>
      '/bidan/konsultasi/$id/messages';
  static String bidanKonsultasiAttachment(int id, int attachmentId) =>
      '/bidan/konsultasi/$id/attachment/$attachmentId';

  // ── Chatbot Orang Tua ──────────────────────────────────
  static const String chatbotBootstrap = '/chatbot/bootstrap';
  static const String chatbotSend = '/chatbot/send';
  static const String chatbotMessages = '/chatbot/messages';
  static const String chatbotSearch = '/chatbot/search';
  static const String chatbotConsultationRequest =
      '/chatbot/consultation/request';
  static const String chatbotConsultationMessage =
      '/chatbot/consultation/message';
  static const String chatbotConsultationCancel =
      '/chatbot/consultation/cancel';
  static const String chatbotConsultationEnd = '/chatbot/consultation/end';
  static String chatbotAttachment(int id) => '/chatbot/attachment/$id';
}
