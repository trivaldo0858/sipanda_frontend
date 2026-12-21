import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sipanda_app/features/auth/providers/auth_provider.dart';
import 'package:sipanda_app/features/auth/services/auth_service.dart';
import 'package:sipanda_app/features/anak/models/anak_model.dart';
import 'package:sipanda_app/features/anak/providers/anak_provider.dart';
import 'package:sipanda_app/features/dashboard/models/dashboard_model.dart';
import 'package:sipanda_app/features/dashboard/providers/dashboard_provider.dart';
import 'package:sipanda_app/features/dashboard/screens/dashboard_ortu_screen.dart';
import 'package:sipanda_app/features/dashboard/services/dashboard_service.dart';
import 'package:sipanda_app/features/chatbot/models/chatbot_model.dart';
import 'package:sipanda_app/features/chatbot/providers/chatbot_provider.dart';
import 'package:sipanda_app/features/chatbot/services/chatbot_service.dart';
import 'package:sipanda_app/core/network/api_client.dart';

class _FakeDashboardService extends DashboardService {
  _FakeDashboardService(this.data) : super(dio: Dio());

  final DashboardOrtu data;

  @override
  Future<DashboardOrtu> getDashboardOrtu() async => data;
}

class _FakeChatbotService extends ChatbotService {
  _FakeChatbotService() : super(dio: Dio());

  @override
  Future<ChatbotBootstrap> bootstrap() async => ChatbotBootstrap(
        messages: [],
        contact: ChatContact(),
        quickQuestions: [],
        childName: 'anak SIPANDA',
      );
}

class _FakeChatbotProvider extends ChatbotProvider {
  _FakeChatbotProvider({ChatbotService? service}) : super(service: service);

  @override
  Future<void> load({bool force = false}) async {
    notifyListeners();
  }

  @override
  void startPolling() {
    // Tidak membuat timer dalam widget test
  }
}

class _FakeAnakProvider extends AnakProvider {
  @override
  Future<void> loadAnakDetail(String nikAnak) async {}
}

DashboardOrtu _dashboardData() => DashboardOrtu(
  daftarAnak: [
    InfoAnak(
      nikAnak: '3201234567890123',
      namaAnak: 'anak SIPANDA',
      tglLahir: '2022-01-02',
      jenisKelamin: 'L',
      fotoUrl: null,
      umurBulan: 46,
      beratTerakhir: 12.5,
      tinggiTerakhir: 88.2,
      lingkarTerakhir: 48.0,
    ),
  ],
  jadwalTerdekat: null,
);

void main() {
  testWidgets('memuat data dashboard dan tetap responsif pada layar sempit', (
    WidgetTester tester,
  ) async {
    final dashboardProvider = DashboardProvider(
      service: _FakeDashboardService(_dashboardData()),
    );
    final authProvider = AuthProvider(service: AuthService(dio: Dio()));

    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    try {
      ApiClient.instance.init();
    } catch (_) {}

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: dashboardProvider),
          ChangeNotifierProvider.value(value: authProvider),
          ChangeNotifierProvider(create: (_) => AnakProvider()),
        ],
        child: const MaterialApp(home: DashboardOrtuScreen()),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Selamat Datang, Bunda!'), findsOneWidget);
    expect(find.text('Anak Sipanda'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('Data Pemeriksaan Terakhir'), findsWidgets);
    expect(find.text('LINGKAR KEPALA'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_outlined), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Jadwal Terdekat'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('Jadwal Terdekat'), findsOneWidget);
    expect(find.textContaining('Update:'), findsNothing);
    expect(find.text('Perkembangan Anak'), findsOneWidget);
    expect(find.text('Profil Anak'), findsOneWidget);
  });

  testWidgets(
    'bottom navigation berpindah ke Profil Anak tanpa mengubah data dashboard',
    (WidgetTester tester) async {
      final dashboardProvider = DashboardProvider(
        service: _FakeDashboardService(_dashboardData()),
      );
      final authProvider = AuthProvider(service: AuthService(dio: Dio()));

      try {
        ApiClient.instance.init();
      } catch (_) {}

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: dashboardProvider),
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider<AnakProvider>(create: (_) => _FakeAnakProvider()),
          ],
          child: const MaterialApp(home: DashboardOrtuScreen()),
        ),
      );
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text('Profil Anak'));
      await tester.pump();

      expect(find.text('DATA ANAK'), findsOneWidget);
      expect(find.text('Anak Sipanda'), findsOneWidget);
      expect(dashboardProvider.ortuData?.daftarAnak, hasLength(1));
      expect(find.text('Keluar Akun'), findsOneWidget);

      await tester.ensureVisible(find.text('Keluar Akun'));
      await tester.pump();
      await tester.tap(find.text('Keluar Akun'));
      await tester.pump();

      expect(find.text('Yakin ingin keluar dari akun?'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pump();
      expect(find.text('Yakin ingin keluar dari akun?'), findsNothing);
    },
  );

  testWidgets(
    'detail anak berhasil dimuat, nama orang tua tampil dengan Title Case',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final dashboardProvider = DashboardProvider(
        service: _FakeDashboardService(_dashboardData()),
      );
      final authProvider = AuthProvider(service: AuthService(dio: Dio()));

      try {
        ApiClient.instance.init();
      } catch (_) {}

      final mockDetail = {
        'success': true,
        'data': {
          'nik_anak': '3201234567890123',
          'nama_anak': 'anak SIPANDA',
          'tgl_lahir': '2022-01-02',
          'jenis_kelamin': 'L',
          'nama_ayah': 'aldo',
          'nama_ibu': 'agung',
          'id_posyandu': 1,
          'umur_bulan': 46,
          'umur_format': '3 tahun 10 bulan',
          'posyandu': {
            'nama_posyandu': 'Posyandu Mawar',
            'alamat': 'Desa Mawar',
          },
        },
      };

      final interceptor = InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.path.contains('/anak/')) {
            return handler.resolve(Response(
              requestOptions: options,
              statusCode: 200,
              data: mockDetail,
            ));
          }
          return handler.next(options);
        },
      );
      ApiClient.instance.dio.interceptors.add(interceptor);
      addTearDown(() => ApiClient.instance.dio.interceptors.clear());

      // Pre-load anak detail data through provider before pumping widget
      final anakProvider = AnakProvider();
      final chatbotProvider = _FakeChatbotProvider(service: _FakeChatbotService());
      await tester.runAsync(() async {
        await anakProvider.loadAnakDetail('3201234567890123');
        await chatbotProvider.load();
      });

      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: dashboardProvider),
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: anakProvider),
            ChangeNotifierProvider.value(value: chatbotProvider),
          ],
          child: const MaterialApp(home: DashboardOrtuScreen()),
        ),
      );
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text('Profil Anak'));
      await tester.pumpAndSettle();

      expect(find.text('DATA ANAK'), findsOneWidget);
      expect(find.text('Anak Sipanda'), findsOneWidget);
      expect(dashboardProvider.ortuData?.daftarAnak, hasLength(1));
      expect(find.text('Agung'), findsOneWidget);
      expect(find.text('Aldo'), findsOneWidget);
    },
  );

  test('AnakModel.fromJson memetakan namaIbu, namaAyah, dan alamatPosyandu dengan benar', () {
    final json = {
      'nik_anak': '3201234567890123',
      'nama_anak': 'Test Anak',
      'tgl_lahir': '2022-01-02',
      'jenis_kelamin': 'L',
      'nama_ayah': 'aldo',
      'nama_ibu': 'agung',
      'id_posyandu': 1,
      'posyandu': {
        'nama_posyandu': 'Posyandu Mawar',
        'alamat': 'Desa Mawar',
      },
    };

    final model = AnakModel.fromJson(json);

    expect(model.namaIbu, 'agung');
    expect(model.namaAyah, 'aldo');
    expect(model.alamatPosyandu, 'Desa Mawar');
  });
}
