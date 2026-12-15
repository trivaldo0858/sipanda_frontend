import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sipanda_app/features/auth/models/auth_model.dart';
import 'package:sipanda_app/features/auth/providers/auth_provider.dart';
import 'package:sipanda_app/features/auth/screens/login_screen.dart';
import 'package:sipanda_app/features/auth/services/auth_service.dart';
import 'package:sipanda_app/core/network/api_exception.dart';

class _FakeAuthService extends AuthService {
  _FakeAuthService(this.loginCallback) : super(dio: Dio());

  final Future<AuthUser> Function(String nikAnak, String tglLahir)
  loginCallback;

  @override
  Future<AuthUser> loginOrangTua({
    required String nikAnak,
    required String tglLahir,
  }) {
    return loginCallback(nikAnak, tglLahir);
  }

  @override
  Future<List<PosyanduItem>> getPosyanduList() async => [];
}

AuthUser _user() => AuthUser(
  idUser: 7,
  role: 'OrangTua',
  token: 'token-orang-tua',
  namaIbu: 'Ibu SIPANDA',
  nikAnak: '3201234567890123',
  namaAnak: 'Anak SIPANDA',
  tglLahirAnak: '2022-01-02',
  jenisKelaminAnak: 'L',
  umurBulanAnak: 46,
  umurFormatAnak: '3 Tahun 10 Bulan',
);

void main() {
  group('Auth role handling', () {
    test('recognizes role names returned with different casing or spacing', () {
      final bidan = AuthUser(idUser: 1, role: 'bIdAn');
      final kader = AuthUser(idUser: 2, role: 'Kader Posyandu');
      final orangTua = AuthUser(idUser: 3, role: 'Orang Tua');

      expect(bidan.isBidan, isTrue);
      expect(kader.isKader, isTrue);
      expect(orangTua.isOrangTua, isTrue);
    });

    test('uses the login endpoint role when API response omits role', () {
      final user = AuthUser.fromLoginResponse({
        'id_user': 1,
        'token': 'token',
      }, defaultRole: 'Bidan');

      expect(user.role, 'Bidan');
      expect(user.isBidan, isTrue);
    });
  });

  test('membaca daftar Posyandu dari response berhalaman', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              data: {
                'data': {
                  'data': [
                    {'id_posyandu': '7', 'nama_posyandu': 'Posyandu Mawar'},
                  ],
                },
              },
            ),
          );
        },
      ),
    );
    final service = AuthService(dio: dio);

    final posyanduList = await service.getPosyanduList();

    expect(posyanduList, hasLength(1));
    expect(posyanduList.single.idPosyandu, 7);
    expect(posyanduList.single.namaPosyandu, 'Posyandu Mawar');
  });

  group('AuthUser Orang Tua', () {
    test('membaca identitas anak dari response login API', () {
      final user = AuthUser.fromOrangTuaResponse({
        'id_user': 7,
        'token': 'token-orang-tua',
        'role': 'OrangTua',
        'profil': {'nama_ibu': 'Ibu SIPANDA', 'alamat': 'Indramayu'},
        'anak_login': {
          'nik_anak': '3201234567890123',
          'nama_anak': 'Anak SIPANDA',
          'tgl_lahir': '2022-01-02',
          'jenis_kelamin': 'L',
          'umur_bulan': 46,
          'umur_format': '3 Tahun 10 Bulan',
        },
      });

      expect(user.role, 'orang_tua');
      expect(user.nikAnak, '3201234567890123');
      expect(user.namaAnak, 'Anak SIPANDA');
      expect(user.tglLahirAnak, '2022-01-02');
    });

    test('membaca response bersarang tanpa mewajibkan ID user tersedia', () {
      final user = AuthUser.fromOrangTuaResponse({
        'user': {'id': null},
        'anak': {
          'id_anak': 21,
          'nik_anak': '3201234567890123',
          'nama_anak': 'Anak SIPANDA',
          'tanggal_lahir': '2022-01-02',
          'umur_bulan': '46',
        },
        'orang_tua': {'nama_ibu': 'Ibu SIPANDA', 'alamat': 'Indramayu'},
      });

      expect(user.idUser, isNull);
      expect(user.role, 'orang_tua');
      expect(user.nikAnak, '3201234567890123');
      expect(user.namaIbu, 'Ibu SIPANDA');
      expect(user.umurBulanAnak, 46);
    });
  });

  group('AuthProvider login Orang Tua', () {
    test(
      'menunjukkan loading lalu authenticated saat login berhasil',
      () async {
        final completer = Completer<AuthUser>();
        final provider = AuthProvider(
          service: _FakeAuthService((_, _) => completer.future),
        );

        final login = provider.loginOrangTua(
          nikAnak: '3201234567890123',
          tglLahir: '2022-01-02',
        );

        expect(provider.isLoading, isTrue);
        completer.complete(_user());

        expect(await login, isTrue);
        expect(provider.isAuthenticated, isTrue);
        expect(provider.user?.nikAnak, '3201234567890123');
      },
    );

    test('menyimpan pesan API saat login gagal', () async {
      final provider = AuthProvider(
        service: _FakeAuthService(
          (_, _) async => throw ApiException(
            message: 'NIK Balita atau Tanggal Lahir tidak sesuai.',
            statusCode: 422,
          ),
        ),
      );

      expect(
        await provider.loginOrangTua(
          nikAnak: '3201234567890123',
          tglLahir: '2022-01-02',
        ),
        isFalse,
      );
      expect(provider.status, AuthStatus.error);
      expect(
        provider.errorMessage,
        'NIK Balita atau Tanggal Lahir tidak sesuai.',
      );
    });
  });

  test('memulihkan sesi Orang Tua dan identitas anak dari storage', () async {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'token-orang-tua',
      'auth_role': 'OrangTua',
      'auth_user_id': 7,
      'auth_nik_anak': '3201234567890123',
      'auth_nama_anak': 'Anak SIPANDA',
    });
    final service = AuthService(dio: Dio());
    final provider = AuthProvider(service: service);

    await provider.checkSession();

    expect(provider.isAuthenticated, isTrue);
    expect(provider.user?.role, 'OrangTua');
    expect(provider.user?.nikAnak, '3201234567890123');
    expect(provider.user?.namaAnak, 'Anak SIPANDA');
  });

  test('mengirim endpoint dan payload API yang sesuai website', () async {
    final dio = Dio();
    RequestOptions? capturedRequest;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.cancel,
            ),
          );
        },
      ),
    );
    final service = AuthService(dio: dio);

    await expectLater(
      service.loginOrangTua(
        nikAnak: '3201234567890123',
        tglLahir: '2022-01-02',
      ),
      throwsA(isA<ApiException>()),
    );

    expect(capturedRequest?.path, '/auth/login/orang-tua');
    expect(capturedRequest?.data, {
      'nik_anak': '3201234567890123',
      'tgl_lahir': '2022-01-02',
    });
  });

  test(
    'menormalisasi tanggal dan menyimpan sesi response Orang Tua bersarang',
    () async {
      SharedPreferences.setMockInitialValues({});
      final dio = Dio();
      RequestOptions? capturedRequest;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            capturedRequest = options;
            handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'success': true,
                  'token': 'token-orang-tua',
                  'data': {
                    'user': {'id': null},
                    'anak': {
                      'id_anak': 21,
                      'nik_anak': '3201234567890123',
                      'nama_anak': 'Anak SIPANDA',
                      'tanggal_lahir': '2025-02-10',
                      'umur_bulan': '22',
                    },
                    'orang_tua': {'nama_ibu': 'Ibu SIPANDA'},
                  },
                },
              ),
            );
          },
        ),
      );

      final user = await AuthService(
        dio: dio,
      ).loginOrangTua(nikAnak: '3201234567890123', tglLahir: '10/02/2025');
      final prefs = await SharedPreferences.getInstance();

      expect(capturedRequest?.data['tgl_lahir'], '2025-02-10');
      expect(user.idUser, isNull);
      expect(prefs.getString('auth_token'), 'token-orang-tua');
      expect(prefs.getString('auth_role'), 'orang_tua');
      expect(prefs.getInt('auth_user_id'), isNull);
      expect(prefs.getString('auth_nik_anak'), '3201234567890123');
    },
  );

  testWidgets('memvalidasi NIK dan tanggal lahir sesuai website', (
    WidgetTester tester,
  ) async {
    final provider = AuthProvider(
      service: _FakeAuthService((_, _) async => _user()),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pump();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pump();

    expect(find.text('NIK anak wajib diisi.'), findsOneWidget);
    expect(find.text('Tanggal lahir anak wajib diisi.'), findsOneWidget);
  });

  testWidgets('role Posyandu dan Bidan membuka form login masing-masing', (
    WidgetTester tester,
  ) async {
    final provider = AuthProvider(
      service: _FakeAuthService((_, _) async => _user()),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Posyandu'));
    await tester.pumpAndSettle();
    expect(find.text('Login Posyandu'), findsOneWidget);
    expect(find.text('Daftar Posyandu belum tersedia.'), findsOneWidget);

    await tester.tap(find.text('Bidan'));
    await tester.pumpAndSettle();
    expect(find.text('Login Bidan'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
  });

  testWidgets('menavigasi ke dashboard setelah login berhasil', (
    WidgetTester tester,
  ) async {
    final provider = AuthProvider(
      service: _FakeAuthService((nikAnak, tglLahir) async {
        expect(nikAnak, '3201234567890123');
        expect(tglLahir, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
        return _user();
      }),
    );
    final router = GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/dashboard/ortu',
          builder: (context, state) =>
              const Scaffold(body: Text('Dashboard Orang Tua')),
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).first,
      '3201234567890123',
    );
    await tester.tap(find.text('Pilih tanggal lahir anak'));
    await tester.pumpAndSettle();

    final today = DateTime.now().day.toString();
    await tester.tap(find.text(today).last);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard Orang Tua'), findsOneWidget);
  });
}
