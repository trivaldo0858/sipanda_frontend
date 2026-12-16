import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sipanda_app/core/network/api_client.dart';
import 'package:sipanda_app/features/auth/providers/auth_provider.dart';
import 'package:sipanda_app/features/anak/models/anak_model.dart';
import 'package:sipanda_app/features/anak/providers/anak_provider.dart';
import 'package:sipanda_app/features/dashboard/screens/dashboard_posyandu_screen.dart';
import 'package:sipanda_app/features/dashboard/providers/dashboard_provider.dart';
import 'package:sipanda_app/features/imunisasi/providers/imunisasi_provider.dart';
import 'package:sipanda_app/features/jadwal/models/jadwal_model.dart';
import 'package:sipanda_app/features/jadwal/providers/jadwal_provider.dart';
import 'package:sipanda_app/features/pemeriksaan/models/pemeriksaan_model.dart';
import 'package:sipanda_app/features/pemeriksaan/providers/pemeriksaan_provider.dart';

void main() {
  setUpAll(ApiClient.instance.init);

  Widget createApp({
    List<JadwalModel> agendas = const [],
    bool imunisasiError = false,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider<DashboardProvider>(
          create: (_) => _FakeDashboardProvider(),
        ),
        ChangeNotifierProvider<AnakProvider>(
          create: (_) => _FakeAnakProvider(),
        ),
        ChangeNotifierProvider<PemeriksaanProvider>(
          create: (_) => _FakePemeriksaanProvider(),
        ),
        ChangeNotifierProvider<JadwalProvider>(
          create: (_) => _FakeJadwalProvider(agendas),
        ),
        ChangeNotifierProvider<ImunisasiProvider>(
          create: (_) => _FakeImunisasiProvider(imunisasiError),
        ),
      ],
      child: const MaterialApp(home: DashboardPosyanduScreen()),
    );
  }

  testWidgets('Posyandu dashboard shows upcoming schedule agendas', (
    tester,
  ) async {
    final date = DateTime.now();
    final agenda = JadwalModel(
      idJadwal: 1,
      tglKegiatan:
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      lokasi: 'Balai RW',
      agenda: 'Imunisasi Bulanan',
    );

    await tester.pumpWidget(createApp(agendas: [agenda]));
    await tester.pumpAndSettle();

    expect(find.text('Imunisasi Bulanan'), findsOneWidget);
    expect(find.textContaining('Balai RW'), findsOneWidget);

    await tester.tap(find.text('Jadwal').last);
    await tester.pumpAndSettle();

    expect(find.text('DETAIL AGENDA TERPILIH'), findsOneWidget);
    expect(find.text('Sesi Pelayanan: Imunisasi Bulanan'), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Bagikan Jadwal'), findsOneWidget);
  });

  test('a date-only schedule for today remains upcoming', () {
    final today = DateTime.now();
    final schedule = JadwalModel(
      idJadwal: 2,
      tglKegiatan:
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}',
      lokasi: 'Balai RW',
    );

    expect(schedule.isUpcoming, isTrue);
    expect(schedule.isPast, isFalse);
  });

  testWidgets('Posyandu schedule hides raw imunisasi SQL errors', (
    tester,
  ) async {
    await tester.pumpWidget(createApp(imunisasiError: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jadwal').last);
    await tester.pumpAndSettle();

    expect(find.textContaining('SQLSTATE'), findsNothing);
    expect(find.textContaining('Imunisasi gagal dimuat'), findsNothing);
    expect(find.text('Data imunisasi belum tersedia.'), findsOneWidget);
  });

  testWidgets('Posyandu tabs filter children and save a weighing record', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(createApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Data Anak'));
    await tester.pumpAndSettle();
    expect(find.text('Adelita'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Anggga');
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(find.text('NIK 3201010101010001'), findsOneWidget);
    expect(find.text('Adelita'), findsNothing);
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pemeriksaan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih balita'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adelita'));
    await tester.pumpAndSettle();

    final formFields = tester.widgetList<TextFormField>(
      find.byType(TextFormField),
    );
    final weightField = find.byWidget(formFields.elementAt(1));
    final heightField = find.byWidget(formFields.elementAt(2));
    await tester.enterText(weightField, '12,5');
    await tester.enterText(heightField, '85,0');
    await tester.ensureVisible(find.text('Simpan penimbangan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan penimbangan'));
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Penimbangan Terbaru'), findsOneWidget);
    expect(find.text('12.5 kg'), findsOneWidget);
    expect(find.text('85.0 cm'), findsOneWidget);
    expect(find.text('Pemeriksaan berhasil dicatat.'), findsOneWidget);
  });
}

class _FakeAnakProvider extends AnakProvider {
  final List<AnakModel> _all = [
    AnakModel(
      nikAnak: '3271014505240000',
      idPosyandu: 1,
      namaAnak: 'Adelita',
      tglLahir: '2025-02-10',
      jenisKelamin: 'P',
      namaAyah: 'Ayah Juni',
      namaIbu: 'Juni',
    ),
    AnakModel(
      nikAnak: '3271014505240001',
      idPosyandu: 1,
      namaAnak: 'aldo',
      tglLahir: '2025-11-28',
      jenisKelamin: 'L',
      namaAyah: 'Ayah Adelia',
      namaIbu: 'Adelia',
    ),
    AnakModel(
      nikAnak: '3201010101010001',
      idPosyandu: 1,
      namaAnak: 'Anggga',
      tglLahir: '2024-01-15',
      jenisKelamin: 'L',
      namaAyah: 'Ayah Anggga',
      namaIbu: 'Contoh Nama Ibu',
    ),
  ];
  List<AnakModel> _visible = [];

  @override
  List<AnakModel> get anakList => _visible;

  @override
  Future<void> loadAnakList({String? search, int? idPosyandu}) async {
    final query = search?.toLowerCase();
    _visible = query == null
        ? _all
        : _all
              .where(
                (child) =>
                    child.namaAnak.toLowerCase().contains(query) ||
                    child.nikAnak.contains(query) ||
                    (child.namaIbu?.toLowerCase().contains(query) ?? false),
              )
              .toList();
    notifyListeners();
  }
}

class _FakeDashboardProvider extends DashboardProvider {
  @override
  Future<void> loadKader() async {}
}

class _FakeJadwalProvider extends JadwalProvider {
  _FakeJadwalProvider(this._agendas);

  final List<JadwalModel> _agendas;

  @override
  List<JadwalModel> get list => _agendas;

  @override
  List<JadwalModel> get upcoming => List.of(_agendas);

  @override
  Future<void> loadList({String? filter}) async {}
}

class _FakeImunisasiProvider extends ImunisasiProvider {
  _FakeImunisasiProvider(this._hasError);

  final bool _hasError;

  @override
  ImunisasiStatus get status =>
      _hasError ? ImunisasiStatus.error : super.status;

  @override
  String? get errorMessage => _hasError
      ? "SQLSTATE[42S22]: Unknown column 'id_posyandu'"
      : super.errorMessage;

  @override
  Future<void> loadList({String? search, int? idPosyandu}) async {}
}

class _FakePemeriksaanProvider extends PemeriksaanProvider {
  final List<PemeriksaanModel> _records = [];

  @override
  List<PemeriksaanModel> get list => _records;

  @override
  Future<void> loadList({String? nikAnak}) async {}

  @override
  Future<bool> catat({
    required String nikAnak,
    required String tglPeriksa,
    required double beratBadan,
    required double tinggiBadan,
    required double lingkarKepala,
    String? keluhan,
    int? idJadwal,
  }) async {
    _records.add(
      PemeriksaanModel(
        idPeriksa: 1,
        nikAnak: nikAnak,
        idPosyandu: 1,
        tglPeriksa: tglPeriksa,
        beratBadan: beratBadan,
        tinggiBadan: tinggiBadan,
        lingkarKepala: lingkarKepala,
        statusValidasi: 'Menunggu',
        namaAnak: 'Adelita',
      ),
    );
    notifyListeners();
    return true;
  }
}
