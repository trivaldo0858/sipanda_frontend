// lib/router/app_router.dart

import 'package:go_router/go_router.dart';

import '../features/auth/providers/auth_provider.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/dashboard/screens/dashboard_ortu_screen.dart';
import '../features/dashboard/screens/dashboard_bidan_screen.dart';
import '../features/dashboard/screens/dashboard_posyandu_screen.dart';
import '../features/anak/screens/data_anak_screen.dart';
import '../features/anak/screens/form_tambah_anak_screen.dart';
import '../features/anak/screens/detail_anak_screen.dart';
import '../features/anak/models/anak_model.dart';
import '../features/pemeriksaan/screens/pilih_anak_pemeriksaan_screen.dart';
import '../features/imunisasi/screens/catat_imunisasi_screen.dart';
import '../features/imunisasi/screens/daftar_imunisasi_screen.dart';
import '../features/jadwal/screens/jadwal_screen.dart';
import '../features/notifikasi/screens/notifikasi_screen.dart';
import '../features/laporan/screens/laporan_screen.dart';
import '../features/kms/screens/kms_screen.dart';
import '../features/chatbot/screens/chatbot_screen.dart';

class AppRouter {
  AppRouter(this._auth);

  final AuthProvider _auth;

  late final GoRouter router = GoRouter(
    initialLocation: '/login',
    refreshListenable: _auth,
    redirect: (context, state) {
      final initialized = _auth.sessionInitialized;
      final loggedIn = _auth.isAuthenticated;
      final loggingIn = state.matchedLocation == '/login';
      final role = _normalizeRole(_auth.user?.role);

      // Tunggu bootstrap sesi selesai agar tidak flash ke login/dashboard salah.
      if (!initialized) {
        return loggingIn ? null : '/login';
      }

      if (!loggedIn) {
        return loggingIn ? null : '/login';
      }

      final home = _homeForRole(role);
      if (loggingIn) return home;

      // Guard akses lintas role.
      final location = state.matchedLocation;
      if (!_isAllowed(location, role)) {
        return home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/dashboard/kader',
        name: 'dashboard-kader',
        builder: (context, state) => const DashboardPosyanduScreen(),
      ),
      GoRoute(
        path: '/dashboard/bidan',
        name: 'dashboard-bidan',
        builder: (context, state) => const DashboardBidanScreen(),
      ),
      GoRoute(
        path: '/dashboard/ortu',
        name: 'dashboard-ortu',
        builder: (context, state) => const DashboardOrtuScreen(),
      ),
      GoRoute(
        path: '/chatbot',
        name: 'chatbot',
        builder: (context, state) => const ChatbotScreen(),
      ),
      GoRoute(
        path: '/anak',
        name: 'anak',
        builder: (context, state) => const DataAnakScreen(),
      ),
      GoRoute(
        path: '/anak/tambah',
        name: 'anak-tambah',
        builder: (context, state) {
          final anakEdit = state.extra as AnakModel?;
          return FormTambahAnakScreen(anakEdit: anakEdit);
        },
      ),
      GoRoute(
        path: '/anak/:nik',
        name: 'anak-detail',
        builder: (context, state) {
          final nik = state.pathParameters['nik'] ?? '';
          return DetailAnakScreen(nikAnak: nik);
        },
      ),
      GoRoute(
        path: '/pemeriksaan/catat',
        name: 'pemeriksaan-catat',
        builder: (context, state) => const PilihAnakPemeriksaanScreen(),
      ),
      GoRoute(
        path: '/imunisasi/catat',
        name: 'imunisasi-catat',
        builder: (context, state) {
          final nikAnak = state.uri.queryParameters['nik_anak'] ?? '';
          return CatatImunisasiScreen(nikAnak: nikAnak);
        },
      ),
      GoRoute(
        path: '/imunisasi/daftar',
        name: 'imunisasi-daftar',
        builder: (context, state) => const DaftarImunisasiScreen(),
      ),
      GoRoute(
        path: '/jadwal',
        name: 'jadwal',
        builder: (context, state) => const JadwalScreen(),
      ),
      GoRoute(
        path: '/notifikasi',
        name: 'notifikasi',
        builder: (context, state) => const NotifikasiScreen(),
      ),
      GoRoute(
        path: '/kms/:nikAnak',
        name: 'kms',
        builder: (context, state) {
          final nikAnak = state.pathParameters['nikAnak'] ?? '';
          return KmsScreen(nikAnak: nikAnak);
        },
      ),
      GoRoute(
        path: '/laporan',
        name: 'laporan',
        builder: (context, state) => const LaporanScreen(),
      ),
    ],
  );

  void dispose() {
    router.dispose();
  }

  static String _normalizeRole(String? role) {
    return (role ?? '').toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
  }

  static String _homeForRole(String role) {
    return switch (role) {
      'kader' || 'posyandu' || 'kaderposyandu' => '/dashboard/kader',
      'bidan' => '/dashboard/bidan',
      'orangtua' || 'ortu' => '/dashboard/ortu',
      _ => '/login',
    };
  }

  static bool _isAllowed(String location, String role) {
    bool isKader = role == 'kader' || role == 'posyandu' || role == 'kaderposyandu';
    bool isBidan = role == 'bidan';
    bool isOrtu = role == 'orangtua' || role == 'ortu';

    if (location == '/login') return true;

    // Rute umum (bisa diakses sesuai kebutuhan role).
    if (location == '/notifikasi') return isKader || isBidan || isOrtu;
    if (location == '/chatbot') return isOrtu;

    if (isKader) {
      return location.startsWith('/dashboard/kader') ||
          location == '/anak' ||
          location.startsWith('/anak/') ||
          location.startsWith('/pemeriksaan') ||
          location.startsWith('/imunisasi') ||
          location.startsWith('/jadwal') ||
          location.startsWith('/kms') ||
          location == '/laporan';
    }

    if (isBidan) {
      return location.startsWith('/dashboard/bidan') ||
          location.startsWith('/bidan/konsultasi') ||
          location == '/anak' ||
          location.startsWith('/anak/') ||
          location.startsWith('/imunisasi') ||
          location.startsWith('/pemeriksaan') ||
          location.startsWith('/kms') ||
          location == '/jadwal' ||
          location.startsWith('/jadwal/') ||
          location == '/laporan';
    }

    if (isOrtu) {
      return location.startsWith('/dashboard/ortu') ||
          location == '/chatbot';
    }

    return false;
  }
}
