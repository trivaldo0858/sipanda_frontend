import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sipanda_app/features/auth/providers/auth_provider.dart';
import 'package:sipanda_app/features/auth/services/auth_service.dart';
import 'package:sipanda_app/features/dashboard/models/dashboard_model.dart';
import 'package:sipanda_app/features/dashboard/providers/dashboard_provider.dart';
import 'package:sipanda_app/features/dashboard/screens/dashboard_ortu_screen.dart';
import 'package:sipanda_app/features/dashboard/services/dashboard_service.dart';

class _FakeDashboardService extends DashboardService {
  _FakeDashboardService(this.data) : super(dio: Dio());

  final DashboardOrtu data;

  @override
  Future<DashboardOrtu> getDashboardOrtu() async => data;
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

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: dashboardProvider),
          ChangeNotifierProvider.value(value: authProvider),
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

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: dashboardProvider),
            ChangeNotifierProvider.value(value: authProvider),
          ],
          child: const MaterialApp(home: DashboardOrtuScreen()),
        ),
      );
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text('Profil Anak'));
      await tester.pump();

      expect(find.text('DATA ANAK'), findsOneWidget);
      expect(find.text('anak SIPANDA'), findsOneWidget);
      expect(dashboardProvider.ortuData?.daftarAnak, hasLength(1));
      expect(find.text('Keluar Akun'), findsOneWidget);

      await tester.ensureVisible(find.text('Keluar Akun'));
      await tester.pump();
      await tester.tap(find.text('Keluar Akun'));
      await tester.pump();

      expect(find.text('Konfirmasi Logout'), findsOneWidget);
      expect(
        find.text('Yakin ingin keluar dari akun SIPANDA?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Batal'));
      await tester.pump();
      expect(find.text('Konfirmasi Logout'), findsNothing);
    },
  );
}
