// lib/features/dashboard/screens/dashboard_bidan_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../providers/dashboard_provider.dart';
import '../models/dashboard_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../anak/screens/data_anak_screen.dart';
import '../../jadwal/screens/jadwal_screen.dart';
import '../../bidan_konsultasi/screens/bidan_konsultasi_screen.dart';

class DashboardBidanScreen extends StatefulWidget {
  const DashboardBidanScreen({super.key});
  @override
  State<DashboardBidanScreen> createState() => _DashboardBidanScreenState();
}

class _DashboardBidanScreenState extends State<DashboardBidanScreen> {
  int _currentIndex = 0;

  static const Color _primary = Color(0xFF0D6EFD);
  static const Color _primaryDark = Color(0xFF0A58CA);
  static const Color _textDark = Color(0xFF1E293B);
  static const Color _textGrey = Color(0xFF64748B);
  static const Color _background = Color(0xFFF7F9FC);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _border = Color(0xFFE2E8F0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().loadBidan();
    });
  }

  String _getInisial(String? nama) {
    if (nama == null || nama.isEmpty) return 'B';
    final words = nama.trim().split(' ');
    if (words.length >= 2) return '${words[0][0]}${words[1][0]}'.toUpperCase();
    return nama.substring(0, nama.length >= 2 ? 2 : 1).toUpperCase();
  }

  Future<void> _showLogoutDialog(
    BuildContext context,
    AuthProvider auth,
  ) async {
    final nama = auth.user?.namaBidan ?? 'Bidan';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFF6F42C1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  _getInisial(nama),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bidan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    nama,
                    style: const TextStyle(fontSize: 13, color: _textGrey),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: const Text('Yakin ingin keluar dari akun?'),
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
      if (mounted) context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildBerandaTab(),
            _buildDataBalitaTab(),
            _buildKonsultasiTab(),
            _buildJadwalTab(),
            _buildProfilTab(),
          ],
        ),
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
            icon: Icon(Icons.child_care_outlined),
            activeIcon: Icon(Icons.child_care_rounded),
            label: 'Data Balita',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.message_outlined),
            activeIcon: Icon(Icons.message_rounded),
            label: 'Konsultasi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            activeIcon: Icon(Icons.calendar_month_rounded),
            label: 'Jadwal',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildBerandaTab() {
    return Consumer<DashboardProvider>(
      builder: (context, provider, _) {
        return RefreshIndicator(
          color: _primary,
          onRefresh: () => provider.loadBidan(),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildAppBar()),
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
                          color: _textGrey,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          provider.errorMessage ?? 'Gagal memuat',
                          style: const TextStyle(color: _textGrey),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: provider.loadBidan,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _buildStatGrid(provider.bidanData),
                      const SizedBox(height: 24),
                      _buildLayananUtama(),
                      const SizedBox(height: 24),
                      _buildAktivitasTerbaru(
                        provider.bidanData?.aktivitasTerbaru ?? [],
                      ),
                    ]),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ── AppBar mirip Kader ────────────────────────────────
  Widget _buildAppBar() {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final nama = auth.user?.namaBidan ?? '';
        final inisial = _getInisial(nama);
        return Container(
          color: _cardWhite,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Halo, Bidan!',
                      style: TextStyle(fontSize: 14, color: _textGrey),
                    ),
                    Text(
                      nama.isNotEmpty ? nama : 'Bidan',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _textDark,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _showLogoutDialog(context, auth),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6F42C1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      inisial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatGrid(DashboardBidan? data) {
    final stats = [
      _StatData(
        label: 'TOTAL POSYANDU',
        value: data?.totalPosyandu ?? 0,
        caption: 'Posyandu tempat bertugas',
        icon: Icons.apartment_rounded,
        color: const Color(0xFF4F46E5),
        bgColor: const Color(0xFFEEF2FF),
      ),
      _StatData(
        label: 'TOTAL ANAK',
        value: data?.totalAnak ?? 0,
        caption: 'Anak di seluruh Posyandu',
        icon: Icons.groups_rounded,
        color: _primary,
        bgColor: const Color(0xFFEAF2FF),
      ),
      _StatData(
        label: 'TOTAL PEMERIKSAAN',
        value: data?.totalPemeriksaan ?? 0,
        caption: 'Catatan seluruh Posyandu',
        icon: Icons.assignment_outlined,
        color: _primary,
        bgColor: const Color(0xFFEAF2FF),
      ),
      _StatData(
        label: 'TOTAL IMUNISASI',
        value: data?.totalImunisasi ?? 0,
        caption: 'Catatan seluruh Posyandu',
        icon: Icons.verified_outlined,
        color: const Color(0xFF198754),
        bgColor: const Color(0xFFD1E7DD),
      ),
    ];

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildStatItem(stats[0])),
            const SizedBox(width: 12),
            Expanded(child: _buildStatItem(stats[1])),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildStatItem(stats[2])),
            const SizedBox(width: 12),
            Expanded(child: _buildStatItem(stats[3])),
          ],
        ),
        if (data != null &&
            (data.balitaPerluImunisasi > 0 ||
                data.pemeriksaanMenungguValidasi > 0)) ...[
          const SizedBox(height: 12),
          _buildPerluTindakan(data),
        ],
      ],
    );
  }

  Widget _buildStatItem(_StatData stat) {
    return Container(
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  stat.label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _textGrey,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: stat.bgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(stat.icon, color: stat.color, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${stat.value}',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            stat.caption,
            style: const TextStyle(fontSize: 10, color: _textGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildPerluTindakan(DashboardBidan data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _primaryDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.notifications_active_outlined,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${data.balitaPerluImunisasi} balita perlu imunisasi',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                if (data.pemeriksaanMenungguValidasi > 0)
                  Text(
                    '${data.pemeriksaanMenungguValidasi} pemeriksaan menunggu validasi',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLayananUtama() {
    final menus = [
      _MenuData(
        icon: Icons.vaccines_outlined,
        label: 'Input\nImunisasi',
        color: const Color(0xFF6F42C1),
        bgColor: const Color(0xFFF0EBFF),
        onTap: () => context.push('/imunisasi/catat'),
      ),
      _MenuData(
        icon: Icons.medical_services_outlined,
        label: 'Daftar\nImunisasi',
        color: const Color(0xFF6F42C1),
        bgColor: const Color(0xFFF0EBFF),
        onTap: () => context.push('/imunisasi/daftar'),
      ),
      _MenuData(
        icon: Icons.bar_chart_rounded,
        label: 'Laporan\nBulanan',
        color: _primary,
        bgColor: const Color(0xFFEAF2FF),
        onTap: () => context.push('/laporan'),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Layanan Utama',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _textDark,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: menus
              .map(
                (m) => Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: m == menus.last ? 0 : 12),
                    child: _buildMenuCard(m),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildMenuCard(_MenuData menu) {
    return GestureDetector(
      onTap: menu.onTap,
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          color: _cardWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: menu.bgColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(menu.icon, color: menu.color, size: 24),
            ),
            const SizedBox(height: 10),
            Text(
              menu.label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: _textDark,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAktivitasTerbaru(List<AktivitasBidan> list) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Aktivitas Terbaru',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _currentIndex = 1),
              child: const Text(
                'Lihat Semua',
                style: TextStyle(color: _primary, fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _cardWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: const Center(
              child: Text(
                'Belum ada aktivitas di Posyandu Anda',
                style: TextStyle(color: _textGrey),
              ),
            ),
          )
        else
          ...list.take(5).map((a) => _buildAktivitasItem(a)),
      ],
    );
  }

  Widget _buildAktivitasItem(AktivitasBidan a) {
    final isPemeriksaan = a.isPemeriksaan;
    final color = isPemeriksaan ? _primary : const Color(0xFF198754);
    final bgColor = isPemeriksaan
        ? const Color(0xFFEAF2FF)
        : const Color(0xFFD1E7DD);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isPemeriksaan
                  ? Icons.monitor_heart_outlined
                  : Icons.vaccines_outlined,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        a.namaAnak,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _textDark,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        a.jenis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  a.keterangan,
                  style: const TextStyle(fontSize: 12, color: _textGrey),
                ),
                Text(
                  '${a.lokasi} • ${_formatTanggal(a.tanggal)}',
                  style: const TextStyle(fontSize: 11, color: _textGrey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTanggal(String? tanggal) {
    if (tanggal == null || tanggal.isEmpty) return '-';
    try {
      final dt = DateTime.parse(tanggal);
      return '${dt.day.toString().padLeft(2, '0')}/'
          '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    } catch (_) {
      return tanggal;
    }
  }

  Widget _buildDataBalitaTab() => const DataAnakScreen();

  Widget _buildJadwalTab() => const JadwalScreen();

  // ── Tab Konsultasi ────────────────────────────────
  Widget _buildKonsultasiTab() => const BidanKonsultasiTab();

  // ── Sisa tab ──────────────────────────────────────
  Widget _buildProfilTab() => Scaffold(
    backgroundColor: _background,
    appBar: AppBar(
      title: const Text('Profil'),
      automaticallyImplyLeading: false,
    ),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Consumer<AuthProvider>(
              builder: (context, auth, _) {
                final nama = auth.user?.namaBidan ?? 'Bidan';
                return Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6F42C1),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Center(
                        child: Text(
                          _getInisial(nama),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 28,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      nama,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Bidan',
                      style: TextStyle(fontSize: 13, color: _textGrey),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final auth = context.read<AuthProvider>();
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Konfirmasi Logout'),
                      content: const Text('Yakin ingin keluar?'),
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
                    if (mounted) context.go('/login');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC3545),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                label: const Text(
                  'Keluar dari Akun',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MenuData {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;
  _MenuData({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = const Color(0xFF0D6EFD),
    this.bgColor = const Color(0xFFEAF2FF),
  });
}

class _StatData {
  final String label;
  final int value;
  final String caption;
  final IconData icon;
  final Color color;
  final Color bgColor;
  _StatData({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.color,
    required this.bgColor,
  });
}
