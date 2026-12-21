// lib/features/dashboard/screens/dashboard_ortu_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../providers/dashboard_provider.dart';
import '../models/dashboard_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../anak/providers/anak_provider.dart';
import '../../kms/services/kms_service.dart';
import '../../kms/models/kms_model.dart';
import '../../imunisasi/services/imunisasi_service.dart';
import '../../imunisasi/models/imunisasi_model.dart';
import '../../chatbot/widgets/chatbot_floating_widget.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

const _namaBulanIndonesia = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String _formatTanggalIndonesia(String tanggal, {bool bulanPanjang = false}) {
  try {
    final raw = tanggal.trim();
    DateTime date;
    if (raw.contains('T')) {
      final parsed = DateTime.parse(raw);
      // Gunakan WIB agar tidak bergantung timezone perangkat.
      date = parsed.toUtc().add(const Duration(hours: 7));
    } else {
      final dateOnly = raw.split(' ').first;
      final parts = dateOnly.split('-');
      if (parts.length == 3) {
        date = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
      } else {
        final parsed = DateTime.parse(raw);
        date = parsed.isUtc ? parsed.toUtc().add(const Duration(hours: 7)) : parsed;
      }
    }
    final bulan = _namaBulanIndonesia[date.month - 1];
    final namaBulan = bulanPanjang ? bulan : bulan.substring(0, 3);
    return '${date.day} $namaBulan ${date.year}';
  } catch (_) {
    return tanggal;
  }
}

String _formatBulanTahunIndonesia(DateTime date) {
  return '${_namaBulanIndonesia[date.month - 1]} ${date.year}';
}

class DashboardOrtuScreen extends StatefulWidget {
  const DashboardOrtuScreen({super.key});
  @override
  State<DashboardOrtuScreen> createState() => _DashboardOrtuScreenState();
}

class _DashboardOrtuScreenState extends State<DashboardOrtuScreen> {
  int _currentIndex = 0;
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String? _selectedCalendarDate;
  String? _profileDetailRequestedNik;

  static const Color _primary = Color(0xFF155DFC);
  static const Color _primaryDark = Color(0xFF0A63D8);
  static const Color _textDark = Color(0xFF172B4D);
  static const Color _textGrey = Color(0xFF64748B);
  static const Color _background = Color(0xFFF4F6FB);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _border = Color(0xFFE2E8F0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().loadOrtu();
    });
  }

  String _formatTanggal(String tgl) {
    return _formatTanggalIndonesia(tgl);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          SafeArea(
            child: IndexedStack(
              index: _currentIndex,
              children: [
                _buildBerandaTab(),
                _buildHistoryTab(),
                _buildProfilTab(),
              ],
            ),
          ),
          const Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: ChatbotFloatingWidget(),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: _cardWhite,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        selectedItemColor: _primary,
        unselectedItemColor: _textGrey,
        backgroundColor: _cardWhite,
        elevation: 0,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.show_chart_outlined),
            activeIcon: Icon(Icons.show_chart_rounded),
            label: 'Perkembangan Anak',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profil Anak',
          ),
        ],
      ),
    );
  }

  Widget _buildBerandaTab() {
    return Consumer<DashboardProvider>(
      builder: (context, provider, _) {
        return Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: RefreshIndicator(
                color: _primary,
                onRefresh: () => provider.loadOrtu(),
                child: CustomScrollView(
              slivers: [
                if (provider.isLoading)
                  const SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(color: _primary),
                    ),
                  )
                else if (provider.status == DashboardStatus.error)
                  SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            size: 48,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            provider.errorMessage ?? 'Gagal memuat',
                            style: const TextStyle(color: _textGrey),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: provider.loadOrtu,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildWelcomeHeading(
                          (provider.ortuData?.daftarAnak ?? []).isEmpty
                              ? null
                              : provider.ortuData!.daftarAnak.first,
                        ),
                        const SizedBox(height: 24),
                        ...(provider.ortuData?.daftarAnak ?? []).map(
                          (a) => _buildProfilAnakCard(a),
                        ),
                        const SizedBox(height: 12),
                        _buildSectionHeading('Data Pemeriksaan Terakhir'),
                        const SizedBox(height: 14),
                        ...(provider.ortuData?.daftarAnak ?? []).map(
                          (a) => _buildPemeriksaanTerakhirCard(a),
                        ),
                        const SizedBox(height: 12),
                        _buildPredictionSection(
                          provider.ortuData?.prediksiStunting,
                        ),
                        const SizedBox(height: 12),
                        _buildCalendarSection(
                          provider.ortuData?.kalenderKegiatan ?? const [],
                        ),
                        const SizedBox(height: 24),
                        _buildJadwalSection(provider.ortuData?.jadwalTerdekat),
                      ]),
                    ),
                  ),
              ],
            ),
          ),
        ),
          ],
        );
      },
    );
  }

  Widget _buildWelcomeHeading(_) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EEF8)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Selamat Datang, Bunda!',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: _textDark,
              letterSpacing: -0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading(String title) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 24,
          decoration: BoxDecoration(
            color: _primary,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: _textDark,
              letterSpacing: -0.5,
            ),
          ),
        ),
      ],
    );
  }

  String _getInisialAnak(String? nama) {
    final namaBersih = nama?.trim() ?? '';
    if (namaBersih.isEmpty) return 'A';
    return namaBersih.substring(0, 1).toUpperCase();
  }

  String _capitalizeNamaAnak(String nama) {
    final kata = nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((item) => item.isNotEmpty);
    return kata
        .map((item) {
          final hurufKecil = item.toLowerCase();
          return '${hurufKecil[0].toUpperCase()}${hurufKecil.substring(1)}';
        })
        .join(' ');
  }

  Future<void> _showLogoutDialog(
    BuildContext context,
    AuthProvider auth,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Posyandu-In',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: _primary,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Yakin ingin keluar dari akun?',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
          ],
        ),
        content: const SizedBox.shrink(),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Keluar',
              style: TextStyle(color: Color(0xFFDC3545)),
            ),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await auth.logout();
      if (!context.mounted) return;
      context.go('/login');
    }
  }

  Widget _buildAppBar() {
    return Consumer2<AuthProvider, DashboardProvider>(
      builder: (context, auth, dashboard, _) {
        final daftarAnak = dashboard.ortuData?.daftarAnak ?? [];
        final anakPertama = daftarAnak.isEmpty ? null : daftarAnak.first;
        return Container(
          color: _cardWhite,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Row(
            children: [
              Expanded(
                child: const Text(
                  'Posyandu-In',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: _primary,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _showLogoutDialog(context, auth),
                child: _buildAppBarAvatar(
                  anakPertama,
                  fallbackInisial: anakPertama == null
                      ? _getInisialAnak(null)
                      : _getInisialAnak(anakPertama.namaAnak),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAppBarAvatar(InfoAnak? anak, {required String fallbackInisial}) {
    final fotoUrl = anak?.fotoUrl?.trim();
    final fallback = _buildAvatarInitial(fallbackInisial);

    return Container(
      width: 44,
      height: 44,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(color: _primary, shape: BoxShape.circle),
      child: fotoUrl == null || fotoUrl.isEmpty
          ? fallback
          : Image.network(
              fotoUrl,
              width: 44,
              height: 44,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => fallback,
            ),
    );
  }

  Widget _buildAvatarInitial(String inisial) {
    return Center(
      child: Text(
        inisial,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 17,
        ),
      ),
    );
  }

  Widget _buildProfilAnakCard(InfoAnak anak) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'PROFIL ANAK',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _primary,
                letterSpacing: 1,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _capitalizeNamaAnak(anak.namaAnak),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.fingerprint_rounded, size: 16, color: _textGrey),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'NIK:${anak.nikAnak}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: _textGrey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.cake_outlined, size: 16, color: _textGrey),
              const SizedBox(width: 6),
              Text(
                anak.umurFormat,
                style: const TextStyle(fontSize: 13, color: _textGrey),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: () => setState(() => _currentIndex = 2),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Text(
                'Lihat Detail',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              label: const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPemeriksaanTerakhirCard(InfoAnak anak) {
    if (anak.beratTerakhir == null &&
        anak.tinggiTerakhir == null &&
        anak.lingkarTerakhir == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (anak.beratTerakhir != null)
                Expanded(
                  child: _buildMetrikCard(
                    icon: Icons.monitor_weight_outlined,
                    label: 'BERAT BADAN',
                    value: '${anak.beratTerakhir}',
                    unit: 'kg',
                  ),
                ),
              if (anak.beratTerakhir != null && anak.tinggiTerakhir != null)
                const SizedBox(width: 12),
              if (anak.tinggiTerakhir != null)
                Expanded(
                  child: _buildMetrikCard(
                    icon: Icons.straighten_outlined,
                    label: 'TINGGI BADAN',
                    value: '${anak.tinggiTerakhir}',
                    unit: 'cm',
                  ),
                ),
            ],
          ),
          if (anak.lingkarTerakhir != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetrikCard(
                    icon: Icons.radio_button_checked_outlined,
                    label: 'LINGKAR KEPALA',
                    value: '${anak.lingkarTerakhir}',
                    unit: 'cm',
                  ),
                ),
                const Expanded(child: SizedBox()),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetrikCard({
    required IconData icon,
    required String label,
    required String value,
    required String unit,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: _textGrey),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: _textGrey,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: _primary,
                  ),
                ),
                TextSpan(
                  text: ' $unit',
                  style: const TextStyle(fontSize: 13, color: _textGrey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _riskColor(String kategori) {
    switch (kategori) {
      case 'rendah':
        return const Color(0xFF15803D);
      case 'sedang':
        return const Color(0xFFB45309);
      case 'tinggi':
        return const Color(0xFFB91C1C);
      default:
        return _textGrey;
    }
  }

  Color _riskSurface(String kategori) {
    switch (kategori) {
      case 'rendah':
        return const Color(0xFFF0FDF4);
      case 'sedang':
        return const Color(0xFFFFFBEB);
      case 'tinggi':
        return const Color(0xFFFEF2F2);
      default:
        return _background;
    }
  }

  String _riskLabel(String kategori) {
    switch (kategori) {
      case 'rendah':
        return 'Rendah';
      case 'sedang':
        return 'Sedang';
      case 'tinggi':
        return 'Tinggi';
      default:
        return 'Belum tersedia';
    }
  }

  String _riskDescription(String kategori) {
    switch (kategori) {
      case 'rendah':
        return 'Hasil prediksi menunjukkan kategori risiko rendah berdasarkan data pertumbuhan terbaru.';
      case 'sedang':
        return 'Hasil prediksi menunjukkan kategori risiko sedang berdasarkan data pertumbuhan terbaru.';
      case 'tinggi':
        return 'Hasil prediksi menunjukkan kategori risiko tinggi berdasarkan data pertumbuhan terbaru.';
      default:
        return 'Hasil prediksi belum dapat ditampilkan.';
    }
  }

  Widget _buildPredictionSection(PrediksiStunting? prediction) {
    final kategori = prediction?.prediction?.toLowerCase() ?? '';
    final categories = ['rendah', 'sedang', 'tinggi'];
    final hasProbabilities = categories.every(
      (item) => prediction?.probabilities[item] != null,
    );
    final isSuccess =
        prediction?.status == 'success' &&
        categories.contains(kategori) &&
        hasProbabilities;
    final tone = _riskColor(kategori);
    final surface = _riskSurface(kategori);
    final statusLabel = isSuccess
        ? 'Hasil tersedia'
        : prediction?.reason == 'prediction_failed' ||
              prediction?.reason == 'invalid_probability'
        ? 'Belum dapat ditampilkan'
        : 'Belum tersedia';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeading('Prediksi Risiko Stunting'),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: _cardWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x080F172A),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF2FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        color: _primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hasil Prediksi Risiko Stunting',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _textDark,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Berdasarkan data pertumbuhan anak.',
                            style: TextStyle(fontSize: 12, color: _textGrey),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isSuccess
                              ? const Color(0xFFECFDF3)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          statusLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isSuccess
                                ? const Color(0xFF067647)
                                : _textGrey,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (isSuccess)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: tone.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              kategori == 'rendah'
                                  ? Icons.check_circle_outline
                                  : kategori == 'sedang'
                                  ? Icons.info_outline
                                  : Icons.warning_amber_outlined,
                              color: tone,
                              size: 28,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'KATEGORI RISIKO',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: _textGrey,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _riskLabel(kategori),
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: tone,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _riskDescription(kategori),
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.5,
                                color: Color(0xFF52627A),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Probabilitas kategori ini',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF52627A),
                                  ),
                                ),
                                Text(
                                  '${(prediction!.probabilities[kategori]! * 100).toStringAsFixed(1)}%',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: tone,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...categories.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildProbabilityRow(
                            item,
                            prediction.probabilities[item] ?? 0,
                          ),
                        ),
                      ),
                      if (prediction.tanggalPemeriksaanTerakhir != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Pemeriksaan terakhir: ${_formatTanggal(prediction.tanggalPemeriksaanTerakhir!)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: _textGrey,
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: _buildPredictionEmpty(prediction),
                ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  border: Border(top: BorderSide(color: Color(0xFFEEF2F7))),
                ),
                child: const Text(
                  'Hasil ini merupakan informasi pendukung pemantauan pertumbuhan anak dan bukan diagnosis medis.',
                  style: TextStyle(fontSize: 11, height: 1.5, color: _textGrey),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProbabilityRow(String kategori, double probability) {
    final tone = _riskColor(kategori);
    final percent = (probability * 100).clamp(0, 100).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: tone,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  _riskLabel(kategori),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _textGrey,
                  ),
                ),
              ],
            ),
            Text(
              '${percent.toStringAsFixed(1)}%',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: percent / 100,
            minHeight: 8,
            backgroundColor: const Color(0xFFEEF2F7),
            valueColor: AlwaysStoppedAnimation<Color>(tone),
          ),
        ),
      ],
    );
  }

  Widget _buildPredictionEmpty(PrediksiStunting? prediction) {
    final title = switch (prediction?.reason) {
      'no_exam' => 'Data pemeriksaan belum tersedia',
      'insufficient_exams' => 'Data pemeriksaan belum mencukupi',
      'anthropometry_unavailable' ||
      'invalid_data' => 'Data pertumbuhan belum lengkap',
      'invalid_probability' ||
      'prediction_failed' => 'Hasil prediksi belum dapat ditampilkan',
      'simulation_disabled' => 'Prediksi belum tersedia',
      _ => 'Hasil prediksi belum tersedia',
    };
    final message =
        prediction?.message ?? 'Hasil prediksi belum tersedia saat ini.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(Icons.assignment_outlined, size: 36, color: _primary),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: const TextStyle(fontSize: 12, height: 1.5, color: _textGrey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  DateTime? _parseDate(String value) {
    try {
      final parsed = DateTime.parse(value);
      return parsed.isUtc ? parsed.toLocal() : parsed;
    } catch (_) {
      return null;
    }
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  List<KalenderKegiatan> _eventsForDate(
    List<KalenderKegiatan> events,
    String dateKey,
  ) {
    return events.where((event) {
      final date = _parseDate(event.tanggal);
      return date != null && _dateKey(date) == dateKey;
    }).toList();
  }

  Widget _buildCalendarSection(List<KalenderKegiatan> events) {
    final firstDay = DateTime(_calendarMonth.year, _calendarMonth.month, 1);
    final leadingDays = firstDay.weekday - 1;
    final daysInMonth = DateTime(
      _calendarMonth.year,
      _calendarMonth.month + 1,
      0,
    ).day;
    final todayKey = _dateKey(DateTime.now());
    final selectedEvents = _selectedCalendarDate == null
        ? const <KalenderKegiatan>[]
        : _eventsForDate(events, _selectedCalendarDate!);
    final monthLabel = _formatBulanTahunIndonesia(_calendarMonth);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeading('Kalender Kegiatan Posyandu'),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: _cardWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x080F172A),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Jadwal Posyandu & Imunisasi',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _textDark,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Pilih tanggal untuk melihat kegiatan',
                            style: TextStyle(fontSize: 11, color: _textGrey),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        _calendarMonth = DateTime(
                          _calendarMonth.year,
                          _calendarMonth.month - 1,
                        );
                        _selectedCalendarDate = null;
                      }),
                      icon: const Icon(Icons.chevron_left_rounded),
                      color: _primary,
                      iconSize: 22,
                      visualDensity: VisualDensity.compact,
                    ),
                    Container(
                      constraints: const BoxConstraints(minWidth: 92),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEBF3FF),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        monthLabel,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _primary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        _calendarMonth = DateTime(
                          _calendarMonth.year,
                          _calendarMonth.month + 1,
                        );
                        _selectedCalendarDate = null;
                      }),
                      icon: const Icon(Icons.chevron_right_rounded),
                      color: _primary,
                      iconSize: 22,
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.35,
                  children:
                      const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']
                          .map(
                            (day) => Center(
                              child: Text(
                                day,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: _textGrey,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: GridView.builder(
                  itemCount: leadingDays + daysInMonth,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    childAspectRatio: 1.1,
                  ),
                  itemBuilder: (context, index) {
                    if (index < leadingDays) return const SizedBox.shrink();
                    final day = index - leadingDays + 1;
                    final date = DateTime(
                      _calendarMonth.year,
                      _calendarMonth.month,
                      day,
                    );
                    final key = _dateKey(date);
                    final hasEvent = _eventsForDate(events, key).isNotEmpty;
                    final isSelected = key == _selectedCalendarDate;
                    final isToday = key == todayKey;
                    return InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => setState(() {
                        _selectedCalendarDate = key;
                      }),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: isSelected ? _primary : null,
                              border: isToday
                                  ? Border.all(
                                      color: _primary,
                                      width: isSelected ? 2 : 1.5,
                                    )
                                  : null,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '$day',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: isSelected || isToday
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected ? Colors.white : _textGrey,
                                ),
                              ),
                            ),
                          ),
                          if (hasEvent)
                            Positioned(
                              bottom: 4,
                              child: Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.white : _primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
                ),
                child: _selectedCalendarDate == null
                    ? const Text(
                        'Pilih tanggal pada kalender untuk melihat kegiatan Posyandu dan imunisasi.',
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.5,
                          color: _textGrey,
                        ),
                      )
                    : selectedEvents.isEmpty
                    ? Text(
                        'Tidak ada kegiatan pada ${_formatTanggal(_selectedCalendarDate!)}.',
                        style: const TextStyle(fontSize: 11, color: _textGrey),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${selectedEvents.length} kegiatan pada ${_formatTanggal(_selectedCalendarDate!)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _textDark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...selectedEvents.map(_buildCalendarEvent),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarEvent(KalenderKegiatan event) {
    final isImunisasi = event.jenis.toLowerCase() == 'imunisasi';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        border: Border.all(color: const Color(0xFFEEF2F7)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: isImunisasi
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFDBEAFE),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  event.jenis,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: isImunisasi ? const Color(0xFF15803D) : _primary,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  event.nama,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _textDark,
                  ),
                ),
              ),
            ],
          ),
          if (event.waktu != null || event.lokasi != null) ...[
            const SizedBox(height: 4),
            Text(
              [
                if (event.waktu != null) 'Waktu: ${event.waktu}',
                if (event.lokasi != null) 'Lokasi: ${event.lokasi}',
              ].join('  â€¢  '),
              style: const TextStyle(fontSize: 10, color: _textGrey),
            ),
          ],
          if (event.keterangan != null) ...[
            const SizedBox(height: 3),
            Text(
              event.keterangan!,
              style: const TextStyle(fontSize: 10, color: _textGrey),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildJadwalSection(JadwalTerdekat? jadwal) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeading('Jadwal Terdekat'),
        const SizedBox(height: 12),
        jadwal == null
            ? Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cardWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _border),
                ),
                child: const Center(
                  child: Text(
                    'Belum ada jadwal posyandu',
                    style: TextStyle(color: _textGrey),
                  ),
                ),
              )
            : _buildJadwalCard(jadwal),
      ],
    );
  }

  Widget _buildJadwalCard(JadwalTerdekat jadwal) {
    DateTime? dt;
    try {
      final parsed = DateTime.parse(jadwal.tglKegiatan);
      dt = parsed.isUtc ? parsed.toLocal() : parsed;
    } catch (_) {}
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE9EEF5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            color: const Color(0xFFF8FAFF),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF2FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.event_available_outlined,
                    color: _primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KEGIATAN MENDATANG',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                          color: _primary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Jadwal Posyandu Mendatang',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (dt != null)
                  _buildScheduleDetail(
                    icon: Icons.calendar_month_outlined,
                    label: 'Tanggal kegiatan',
                    value: _formatTanggalIndonesia(
                      jadwal.tglKegiatan,
                      bulanPanjang: true,
                    ),
                    highlighted: true,
                  ),
                if (jadwal.agenda != null) ...[
                  const SizedBox(height: 12),
                  _buildScheduleDetail(
                    icon: Icons.assignment_outlined,
                    label: 'Jenis kegiatan',
                    value: jadwal.agenda!,
                  ),
                ],
                const SizedBox(height: 12),
                _buildScheduleDetail(
                  icon: Icons.location_on_outlined,
                  label: 'Lokasi',
                  value: jadwal.lokasi,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleDetail({
    required IconData icon,
    required String label,
    required String value,
    bool highlighted = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xFFF4F8FF) : Colors.transparent,
        border: highlighted ? Border.all(color: const Color(0xFFDCE9FF)) : null,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _primary, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: Color(0xFF718096),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  softWrap: true,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                    color: Color(0xFF334155),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰
  // HISTORY TAB
  // Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰
  Widget _buildHistoryTab() {
    return Consumer<DashboardProvider>(
      builder: (context, provider, _) {
        final daftarAnak = provider.ortuData?.daftarAnak ?? [];
        late final Widget body;

        if (provider.isLoading || provider.ortuData == null) {
          body = const Center(
            child: CircularProgressIndicator(color: _primary),
          );
        } else if (daftarAnak.isEmpty) {
          body = const Center(
            child: Text(
              'Belum ada data anak',
              style: TextStyle(color: _textGrey),
            ),
          );
        } else {
          final anak = daftarAnak.first;
          body = _HistoryTabContent(
            nikAnak: anak.nikAnak,
            active: _currentIndex == 1,
          );
        }

        return Scaffold(
          backgroundColor: _background,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(80),
            child: _buildAppBar(),
          ),
          body: body,
        );
      },
    );
  }

  // Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰
  // PROFIL TAB
  // Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰
  // Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰
  // PROFIL TAB
  // Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰
  void _ensureProfileDetailLoaded(String nikAnak, AnakProvider provider) {
    if (provider.isLoading ||
        provider.selectedAnak?.nikAnak == nikAnak) {
      return;
    }
    // Izinkan retry jika percobaan sebelumnya gagal (status error).
    // Jangan kunci permanen saat request detail anak gagal.
    if (_profileDetailRequestedNik == nikAnak &&
        provider.status != AnakStatus.error) {
      return;
    }

    _profileDetailRequestedNik = nikAnak;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _currentIndex != 2) {
        if (_profileDetailRequestedNik == nikAnak) {
          _profileDetailRequestedNik = null;
        }
        return;
      }
      provider.loadAnakDetail(nikAnak);
    });
  }

  Widget _buildProfilTab() {
    return Consumer2<AuthProvider, DashboardProvider>(
      builder: (context, auth, dashProvider, _) {
        if (dashProvider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: _primary),
          );
        }

        final listAnak = dashProvider.ortuData?.daftarAnak ?? [];
        if (listAnak.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Belum ada data anak.',
                  style: TextStyle(color: _textGrey),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        title: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Posyandu-In',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: _primary,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Yakin ingin keluar dari akun?',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: _textDark,
                              ),
                            ),
                          ],
                        ),
                        content: const SizedBox.shrink(),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Batal'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text(
                              'Keluar',
                              style: TextStyle(color: Color(0xFFDC3545)),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true && mounted) {
                      await auth.logout();
                      if (!context.mounted) return;
                      context.go('/login');
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFB42318),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFF0B4B4)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.logout_outlined, size: 18),
                  label: const Text(
                    'Keluar Akun',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          );
        }

        return Consumer<AnakProvider>(
          builder: (context, anakProvider, _) {
            final anak = listAnak.first;
            _ensureProfileDetailLoaded(anak.nikAnak, anakProvider);
            final selected = anakProvider.selectedAnak?.nikAnak == anak.nikAnak
                ? anakProvider.selectedAnak
                : null;
            final fromList =
                anakProvider.anakList.where((a) => a.nikAnak == anak.nikAnak);
            final detailAnak = selected ?? (fromList.isNotEmpty ? fromList.first : null);
            final bool isLakiLaki =
                (detailAnak?.jenisKelamin ?? anak.jenisKelamin)
                    .toLowerCase()
                    .contains('laki') ||
                (detailAnak?.jenisKelamin ?? anak.jenisKelamin).toLowerCase() ==
                    'l';
            final namaAnak = detailAnak?.namaAnak ?? anak.namaAnak;
            final tglLahir = detailAnak?.tglLahir ?? anak.tglLahir;
            final namaIbu = detailAnak?.namaIbu?.trim() ?? '';
            final namaAyah = detailAnak?.namaAyah.trim() ?? '';
            final alamatPosyandu = detailAnak?.alamatPosyandu?.trim() ?? '';

            return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(80),
            child: Container(
              color: _cardWhite,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Row(
                children: [
                  Expanded(
                    child: const Text(
                      'Posyandu-In',
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: _primary,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isLakiLaki
                                ? const Color(0xFF0284C7)
                                : Colors.pinkAccent,
                            width: 2.5,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 55,
                          backgroundColor: const Color(0xFFE2E8F0),
                          backgroundImage:
                              anak.fotoUrl != null && anak.fotoUrl!.isNotEmpty
                              ? NetworkImage(anak.fotoUrl!)
                              : null,
                          child: (anak.fotoUrl == null || anak.fotoUrl!.isEmpty)
                              ? Text(
                                  _getInisialAnak(anak.namaAnak),
                                  style: const TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 55,
                                    fontWeight: FontWeight.w800,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _capitalizeNamaAnak(namaAnak),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isLakiLaki
                              ? const Color(0xFFE0F2FE)
                              : const Color(0xFFFCE7F3),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          detailAnak?.umurFormat ?? anak.umurFormat,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isLakiLaki
                                ? const Color(0xFF0369A1)
                                : const Color(0xFF9D174D),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                const Text(
                  'DATA ANAK',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                _buildProfilTile(
                  icon: Icons.fingerprint,
                  title: 'NIK',
                  value: anak.nikAnak,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildProfilGridTile(
                        icon: isLakiLaki ? Icons.male : Icons.female,
                        title: 'JENIS KELAMIN',
                        value: isLakiLaki ? 'Laki-laki' : 'Perempuan',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildProfilGridTile(
                        icon: Icons.calendar_month,
                        title: 'TANGGAL LAHIR',
                        value: _formatTanggal(tglLahir),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                const Text(
                  'DATA ORANG TUA',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                _buildProfilTile(
                  icon: Icons.face_3_outlined,
                  title: 'NAMA IBU',
                  value: namaIbu.isNotEmpty ? _capitalizeNamaAnak(namaIbu) : '-',
                ),
                const SizedBox(height: 12),
                _buildProfilTile(
                  icon: Icons.face_outlined,
                  title: 'NAMA AYAH',
                  value: namaAyah.isNotEmpty ? _capitalizeNamaAnak(namaAyah) : '-',
                ),
                const SizedBox(height: 12),
                _buildProfilTile(
                  icon: Icons.location_on_outlined,
                  title: 'ALAMAT POSYANDU PENDAFTAR',
                  value: alamatPosyandu.isNotEmpty ? alamatPosyandu : '-',
                ),
                const SizedBox(height: 28),
                const Divider(),
                const SizedBox(height: 16),

                Align(
                  alignment: Alignment.center,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          title: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Posyandu-In',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: _primary,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Yakin ingin keluar dari akun?',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: _textDark,
                                ),
                              ),
                            ],
                          ),
                          content: const SizedBox.shrink(),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Batal'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text(
                                'Keluar',
                                style: TextStyle(color: Color(0xFFDC3545)),
                              ),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true && mounted) {
                        await auth.logout();
                        if (!context.mounted) return;
                        context.go('/login');
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB42318),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFF0B4B4)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.logout_outlined, size: 18),
                    label: const Text(
                      'Keluar Akun',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
          });
      },
    );
  }

  Widget _buildProfilTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: _primary, size: 22),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfilGridTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _primary, size: 22),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

// Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰
// HISTORY TAB CONTENT
// Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰
class _HistoryTabContent extends StatefulWidget {
  final String nikAnak;
  final bool active;

  const _HistoryTabContent({required this.nikAnak, required this.active});

  @override
  State<_HistoryTabContent> createState() => _HistoryTabContentState();
}

class _HistoryTabContentState extends State<_HistoryTabContent> {
  KmsModel? _data;
  List<ImunisasiModel> _imunisasiList = [];
  bool _isLoading = true;
  String? _error;

  static const Color _primary = Color(0xFF155DFC);
  static const Color _textDark = Color(0xFF1E293B);
  static const Color _textGrey = Color(0xFF64748B);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _border = Color(0xFFE2E8F0);

  @override
  void initState() {
    super.initState();
    if (widget.active) _load();
  }

  @override
  void didUpdateWidget(covariant _HistoryTabContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active && _data == null && _error == null) {
      _load();
    }
  }

  Future<void> _load() async {
    final kmsService = KmsService();
    final imunService = ImunisasiService();
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      // Load KMS dan Imunisasi bersamaan
      final results = await Future.wait([
        kmsService.getKms(widget.nikAnak),
        imunService.getRiwayat(widget.nikAnak),
      ]);

      setState(() {
        _data = results[0] as KmsModel;
        _imunisasiList = results[1] as List<ImunisasiModel>;
        _isLoading = false;
      });

      debugPrint('DEBUG imunisasi: ${_imunisasiList.length} data');
    } catch (e) {
      debugPrint('DEBUG error: $e');
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _formatTgl(String tgl) {
    return _formatTanggalIndonesia(tgl);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active && _data == null && _error == null) {
      return const SizedBox.shrink();
    }
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _primary));
    }
    if (_error != null || _data == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 48,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(height: 12),
            Text(
              _error ?? 'Gagal memuat',
              style: const TextStyle(color: _textGrey),
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _load, child: const Text('Coba Lagi')),
          ],
        ),
      );
    }

    final data = _data!;
    return RefreshIndicator(
      color: _primary,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Grafik
          _buildGrafik(data),
          const SizedBox(height: 20),

          // Riwayat Imunisasi
          _buildImunisasiSection(),
          const SizedBox(height: 20),

          // Kunjungan Rutin
          _buildKunjunganSection(data),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildGrafik(KmsModel data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Grafik Tumbuh Kembang',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF2FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'KMS Digital',
                style: TextStyle(
                  fontSize: 10,
                  color: _primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _buildLegend('Berat (BB)', _primary),
                  const SizedBox(width: 16),
                  _buildLegend('Tinggi (TB)', const Color(0xFF6F42C1)),
                ],
              ),
              const SizedBox(height: 16),
              data.pemeriksaanUrut.isEmpty
                  ? const SizedBox(
                      height: 160,
                      child: Center(
                        child: Text(
                          'Belum ada data pemeriksaan',
                          style: TextStyle(color: _textGrey),
                        ),
                      ),
                    )
                  : SizedBox(
                      height: 180,
                      child: _GrafikPertumbuhan(
                        pemeriksaan: data.pemeriksaanUrut,
                      ),
                    ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLegend(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: _textGrey)),
      ],
    );
  }

  // Î“Ã¶Ã‡Î“Ã¶Ã‡ Riwayat Imunisasi Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡
  Widget _buildImunisasiSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Riwayat Imunisasi',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
            TextButton(
              onPressed: () {},
              child: const Text(
                'LIHAT SEMUA',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _imunisasiList.isEmpty
            ? Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cardWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _border),
                ),
                child: const Center(
                  child: Text(
                    'Belum ada riwayat imunisasi',
                    style: TextStyle(color: _textGrey),
                  ),
                ),
              )
            : SizedBox(
                height: 120,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _imunisasiList.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final imun = _imunisasiList[index];
                    return Container(
                      width: 110,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _cardWhite,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _border),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: Color(0xFF0A63D8),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            imun.namaVaksin ?? 'Vaksin',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _textDark,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatTgl(imun.tglPemberian),
                            style: const TextStyle(
                              fontSize: 10,
                              color: _textGrey,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ],
    );
  }

  // Î“Ã¶Ã‡Î“Ã¶Ã‡ Kunjungan Rutin Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡Î“Ã¶Ã‡
  Widget _buildKunjunganSection(KmsModel data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kunjungan Rutin',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _textDark,
          ),
        ),
        const SizedBox(height: 12),
        if (data.pemeriksaan.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _cardWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: const Center(
              child: Text(
                'Belum ada data kunjungan',
                style: TextStyle(color: _textGrey),
              ),
            ),
          )
        else
          ...data.pemeriksaan.asMap().entries.map(
            (e) => _buildKunjunganCard(e.value, e.key == 0),
          ),
      ],
    );
  }

  Widget _buildKunjunganCard(KmsPemeriksaan periksa, bool isFirst) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFirst ? _primary.withAlpha(80) : _border,
          width: isFirst ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isFirst)
            const Text(
              'KUNJUNGAN TERAKHIR',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _primary,
                letterSpacing: 0.5,
              ),
            ),
          Text(
            _formatTgl(periksa.tglPeriksa),
            style: TextStyle(
              fontSize: isFirst ? 16 : 14,
              fontWeight: isFirst ? FontWeight.w700 : FontWeight.w600,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildDataItem(
                  label: isFirst ? 'BERAT' : 'BB',
                  value: periksa.beratBadan != null
                      ? '${periksa.beratBadan} kg'
                      : '-',
                  isFirst: isFirst,
                ),
              ),
              Expanded(
                child: _buildDataItem(
                  label: isFirst ? 'TINGGI' : 'TB',
                  value: periksa.tinggiBadan != null
                      ? '${periksa.tinggiBadan} cm'
                      : '-',
                  isFirst: isFirst,
                ),
              ),
              Expanded(
                child: _buildDataItem(
                  label: isFirst ? 'L. KEPALA' : 'LK',
                  value: periksa.lingkarKepala != null
                      ? '${periksa.lingkarKepala} cm'
                      : '-',
                  isFirst: isFirst,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDataItem({
    required String label,
    required String value,
    required bool isFirst,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: _textGrey,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: isFirst ? 16 : 14,
            fontWeight: isFirst ? FontWeight.w700 : FontWeight.w500,
            color: isFirst ? _primary : _textDark,
          ),
        ),
      ],
    );
  }
}

// Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰
// GRAFIK PERTUMBUHAN
// Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰Î“Ã²Ã‰
class _GrafikPertumbuhan extends StatelessWidget {
  final List<KmsPemeriksaan> pemeriksaan;
  const _GrafikPertumbuhan({required this.pemeriksaan});

  @override
  Widget build(BuildContext context) {
    if (pemeriksaan.isEmpty) return const SizedBox();
    final bbData = pemeriksaan
        .where((p) => p.beratBadan != null)
        .map((p) => p.beratBadan!)
        .toList();
    final tbData = pemeriksaan
        .where((p) => p.tinggiBadan != null)
        .map((p) => p.tinggiBadan!)
        .toList();
    final labels = pemeriksaan.map((p) {
      try {
        final parsed = DateTime.parse(p.tglPeriksa);
        final dt = parsed.isUtc ? parsed.toLocal() : parsed;
        return '${dt.month}/${dt.year.toString().substring(2)}';
      } catch (_) {
        return '';
      }
    }).toList();

    return CustomPaint(
      painter: _GrafikPainter(bbData: bbData, tbData: tbData, labels: labels),
      child: const SizedBox.expand(),
    );
  }
}

class _GrafikPainter extends CustomPainter {
  final List<double> bbData;
  final List<double> tbData;
  final List<String> labels;

  _GrafikPainter({
    required this.bbData,
    required this.tbData,
    required this.labels,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 10.0, padR = 10.0, padT = 10.0, padB = 30.0;
    final w = size.width - padL - padR;
    final h = size.height - padT - padB;

    final paintBB = Paint()
      ..color = const Color(0xFF155DFC)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final paintTB = Paint()
      ..color = const Color(0xFF6F42C1)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    if (bbData.length > 1) {
      final minBB = bbData.reduce(math.min);
      final maxBB = bbData.reduce(math.max);
      final range = (maxBB - minBB).clamp(1.0, double.infinity);
      final bgPath = Path();
      for (int i = 0; i < bbData.length; i++) {
        final x = padL + (i / (bbData.length - 1)) * w;
        final y = padT + h - ((bbData[i] - minBB) / range) * h;
        i == 0 ? bgPath.moveTo(x, y) : bgPath.lineTo(x, y);
      }
      bgPath.lineTo(padL + w, padT + h);
      bgPath.lineTo(padL, padT + h);
      bgPath.close();
      canvas.drawPath(
        bgPath,
        Paint()
          ..color = const Color(0xFFEAF2FF).withAlpha(150)
          ..style = PaintingStyle.fill,
      );
    }

    _drawLine(
      canvas,
      bbData,
      paintBB,
      const Color(0xFF155DFC),
      padL,
      padR,
      padT,
      padB,
      size,
    );
    _drawDashedLine(canvas, tbData, paintTB, padL, padR, padT, padB, size);

    if (labels.isNotEmpty) {
      final count = math.min(labels.length, 5);
      for (int i = 0; i < count; i++) {
        final idx = labels.length == 1
            ? 0
            : (i * (labels.length - 1) / (count - 1)).round().clamp(
                0,
                labels.length - 1,
              );
        final x = labels.length == 1
            ? padL + w / 2
            : padL + (idx / (labels.length - 1)) * w;
        final tp = TextPainter(
          text: TextSpan(
            text: labels[idx],
            style: const TextStyle(fontSize: 9, color: Color(0xFF94A3B8)),
          ),
          textDirection: ui.TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x - tp.width / 2, size.height - padB + 6));
      }
    }
  }

  void _drawLine(
    Canvas canvas,
    List<double> data,
    Paint paint,
    Color dotColor,
    double padL,
    double padR,
    double padT,
    double padB,
    Size size,
  ) {
    if (data.isEmpty) return;
    final w = size.width - padL - padR;
    final h = size.height - padT - padB;
    final minV = data.reduce(math.min);
    final maxV = data.reduce(math.max);
    final range = (maxV - minV).clamp(1.0, double.infinity);

    if (data.length == 1) {
      final x = padL + w / 2;
      final y = padT + h / 2;
      canvas.drawCircle(
        Offset(x, y),
        5,
        Paint()
          ..color = dotColor
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        Offset(x, y),
        2.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill,
      );
      return;
    }

    final path = Path();
    for (int i = 0; i < data.length; i++) {
      final x = padL + (i / (data.length - 1)) * w;
      final y = padT + h - ((data[i] - minV) / range) * h;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);

    final dotPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < data.length; i++) {
      final x = padL + (i / (data.length - 1)) * w;
      final y = padT + h - ((data[i] - minV) / range) * h;
      dotPaint.color = dotColor;
      canvas.drawCircle(Offset(x, y), 4, dotPaint);
      dotPaint.color = Colors.white;
      canvas.drawCircle(Offset(x, y), 2, dotPaint);
    }
  }

  void _drawDashedLine(
    Canvas canvas,
    List<double> data,
    Paint paint,
    double padL,
    double padR,
    double padT,
    double padB,
    Size size,
  ) {
    if (data.length < 2) return;
    final w = size.width - padL - padR;
    final h = size.height - padT - padB;
    final minV = data.reduce(math.min);
    final maxV = data.reduce(math.max);
    final range = (maxV - minV).clamp(1.0, double.infinity);

    for (int i = 0; i < data.length - 1; i++) {
      final x1 = padL + (i / (data.length - 1)) * w;
      final y1 = padT + h - ((data[i] - minV) / range) * h;
      final x2 = padL + ((i + 1) / (data.length - 1)) * w;
      final y2 = padT + h - ((data[i + 1] - minV) / range) * h;
      final dx = x2 - x1;
      final dy = y2 - y1;
      final dist = math.sqrt(dx * dx + dy * dy);
      var drawn = 0.0;
      var isDash = true;
      while (drawn < dist) {
        final len = math.min(isDash ? 8.0 : 4.0, dist - drawn);
        final t1 = drawn / dist;
        final t2 = (drawn + len) / dist;
        if (isDash) {
          canvas.drawLine(
            Offset(x1 + dx * t1, y1 + dy * t1),
            Offset(x1 + dx * t2, y1 + dy * t2),
            paint,
          );
        }
        drawn += len;
        isDash = !isDash;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

