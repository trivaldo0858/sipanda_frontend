import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../auth/providers/auth_provider.dart';
import '../../anak/models/anak_model.dart';
import '../../anak/providers/anak_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../imunisasi/providers/imunisasi_provider.dart';
import '../../jadwal/models/jadwal_model.dart';
import '../../jadwal/providers/jadwal_provider.dart';
import '../../jadwal/widgets/tambah_jadwal_bottom_sheet.dart';
import '../../laporan/models/laporan_model.dart';
import '../../laporan/services/laporan_pdf_generator.dart';
import '../../laporan/services/laporan_service.dart';
import '../../pemeriksaan/models/pemeriksaan_model.dart';
import '../../pemeriksaan/providers/pemeriksaan_provider.dart';

class DashboardPosyanduScreen extends StatefulWidget {
  const DashboardPosyanduScreen({super.key});

  @override
  State<DashboardPosyanduScreen> createState() =>
      _DashboardPosyanduScreenState();
}

class _DashboardPosyanduScreenState extends State<DashboardPosyanduScreen> {
  static const Color _primary = Color(0xFF1668FF);
  static const Color _primaryTint = Color(0xFFEFF6FF);
  static const Color _canvas = Color(0xFFF4F7FC);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _ink = Color(0xFF0F172A);
  static const Color _muted = Color(0xFF64748B);
  static const Color _scheduleBlue = Color(0xFF2563EB);
  static const Color _scheduleBlueTint = Color(0xFFEFF6FF);
  static const Color _scheduleGreen = Color(0xFF16A34A);

  int _tabIndex = 0;
  final LaporanService _laporanService = LaporanService();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _childSearchController = TextEditingController();
  final TextEditingController _dateController = TextEditingController(
    text: '09/12/2026',
  );
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _headController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final GlobalKey<FormState> _examFormKey = GlobalKey<FormState>();

  bool _isInitialLoading = true;
  bool _isGeneratingReport = false;
  String? _reportError;
  LaporanModel? _generatedReport;
  String _searchDraft = '';
  String _appliedSearch = '';
  String _genderFilter = 'Semua';
  String _draftGender = 'Semua';
  late DateTime _calendarMonth;
  late DateTime _selectedDay;
  late DateTime? _reportStart;
  late DateTime? _reportEnd;
  late DateTime? _draftReportStart;
  late DateTime? _draftReportEnd;
  _ChildRecord? _selectedChild;
  bool _showAgendaList = false;
  int? _selectedAgendaId;

  List<_ChildRecord> get _children =>
      context.read<AnakProvider>().anakList.map(_childRecordFromModel).toList();

  List<_ExamRecord> get _reportExams => context
      .read<PemeriksaanProvider>()
      .list
      .map(_examRecordFromModel)
      .toList();

  List<JadwalModel> get _agendas => context.read<JadwalProvider>().list;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _dateController.text = _numericDate(now);
    _calendarMonth = DateTime(now.year, now.month);
    _selectedDay = DateTime(now.year, now.month, now.day);
    _reportStart = DateTime(now.year, now.month);
    _reportEnd = now;
    _draftReportStart = _reportStart;
    _draftReportEnd = _reportEnd;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitialData());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _childSearchController.dispose();
    _dateController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _headController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;
    await Future.wait([
      context.read<DashboardProvider>().loadKader(),
      context.read<AnakProvider>().loadAnakList(),
      context.read<PemeriksaanProvider>().loadList(),
      context.read<JadwalProvider>().loadList(),
      context.read<ImunisasiProvider>().loadList(),
    ]);
    if (mounted) setState(() => _isInitialLoading = false);
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      context.read<DashboardProvider>().loadKader(),
      context.read<AnakProvider>().loadAnakList(),
      context.read<PemeriksaanProvider>().loadList(),
      context.read<JadwalProvider>().loadList(),
      context.read<ImunisasiProvider>().loadList(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        toolbarHeight: _tabIndex == 3 ? 82 : kToolbarHeight,
        title: _tabIndex == 3
            ? const Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kelola Jadwal Posyandu',
                    style: TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Atur agenda pelayanan Posyandu dan pantau jadwal kegiatan unit Anda.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 11,
                      height: 1.2,
                    ),
                  ),
                ],
              )
            : const Text(
                'Posyandu-In',
                style: TextStyle(
                  color: _primary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout_rounded, color: _muted),
          ),
          const SizedBox(width: 8),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: _border),
        ),
      ),
      body:
          Consumer5<
            DashboardProvider,
            AnakProvider,
            PemeriksaanProvider,
            JadwalProvider,
            ImunisasiProvider
          >(
            builder: (context, _, _, _, _, _, _) => SafeArea(
              top: false,
              child: _isInitialLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: _primary),
                    )
                  : IndexedStack(
                      index: _tabIndex,
                      children: [
                        _buildDashboard(),
                        _buildChildrenPage(),
                        _buildExaminationPage(),
                        _buildSchedulePage(),
                        _buildReportPage(),
                      ],
                    ),
            ),
          ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildBottomNavigation() {
    const items = [
      (Icons.grid_view_rounded, Icons.grid_view_outlined, 'Dashboard'),
      (Icons.child_care_rounded, Icons.child_care_outlined, 'Data Anak'),
      (
        Icons.monitor_weight_rounded,
        Icons.monitor_weight_outlined,
        'Pemeriksaan',
      ),
      (Icons.calendar_month_rounded, Icons.calendar_month_outlined, 'Jadwal'),
      (Icons.bar_chart_rounded, Icons.bar_chart_outlined, 'Laporan'),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(items.length, (index) {
            final item = items[index];
            final selected = _tabIndex == index;
            return Expanded(
              child: InkWell(
                onTap: () => setState(() => _tabIndex = index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? _primaryTint : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          selected ? item.$1 : item.$2,
                          color: selected ? _primary : _muted,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.$3,
                        maxLines: 1,
                        style: TextStyle(
                          color: selected ? _primary : _muted,
                          fontSize: 10,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildDashboard() {
    final dashboardProvider = context.read<DashboardProvider>();
    final anakProvider = context.read<AnakProvider>();
    final examinationProvider = context.read<PemeriksaanProvider>();
    final jadwalProvider = context.read<JadwalProvider>();
    final dashboard = dashboardProvider.kaderData;
    final children = _children;
    final today = DateTime.now();
    final examinedNiks = _reportExams
        .where(
          (exam) =>
              exam.date.year == today.year && exam.date.month == today.month,
        )
        .map((exam) => exam.nik)
        .toSet();
    final pending = children
        .where((child) => !examinedNiks.contains(child.nik))
        .toList();
    final upcoming = jadwalProvider.upcoming
      ..sort((a, b) => a.tglDateTime.compareTo(b.tglDateTime));
    return _pageScroll(
      children: [
        _pageHeader(
          eyebrow: 'RINGKASAN POSYANDU',
          title: 'Dashboard',
          subtitle:
              'Pantau data anak dan tindak lanjut pemeriksaan di unit Anda.',
        ),
        if (dashboardProvider.status == DashboardStatus.error)
          _errorBanner(
            'Dashboard gagal dimuat: ${dashboardProvider.errorMessage ?? 'Kesalahan tidak diketahui'}',
            dashboardProvider.loadKader,
          ),
        if (anakProvider.status == AnakStatus.error)
          _errorBanner(
            'Data anak gagal dimuat: ${anakProvider.errorMessage ?? 'Kesalahan tidak diketahui'}',
            anakProvider.loadAnakList,
          ),
        if (examinationProvider.status == PemeriksaanStatus.error)
          _errorBanner(
            'Pemeriksaan gagal dimuat: ${examinationProvider.errorMessage ?? 'Kesalahan tidak diketahui'}',
            examinationProvider.loadList,
          ),
        if (jadwalProvider.status == JadwalStatus.error)
          _errorBanner(
            'Jadwal gagal dimuat: ${jadwalProvider.errorMessage ?? 'Kesalahan tidak diketahui'}',
            jadwalProvider.loadList,
          ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.28,
          children: [
            _statCard(
              'Seluruh Anak',
              '${dashboard?.totalBalita ?? children.length}',
              'Terdaftar di Posyandu',
              Icons.groups_rounded,
            ),
            _statCard(
              'Anak Laki-laki',
              '${children.where((child) => child.gender == 'Laki-laki').length}',
              'Data anak terdaftar',
              Icons.boy_rounded,
            ),
            _statCard(
              'Anak Perempuan',
              '${children.where((child) => child.gender == 'Perempuan').length}',
              'Data anak terdaftar',
              Icons.girl_rounded,
            ),
            _statCard(
              'Belum Diperiksa',
              '${pending.length}',
              'Belum ada pemeriksaan bulan ini',
              Icons.calendar_month_rounded,
            ),
          ],
        ),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Jadwal Mendatang',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _tabIndex = 3),
                    child: const Text('Lihat semua'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Kegiatan Posyandu berikutnya.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              if (upcoming.isEmpty)
                _emptyState(
                  Icons.event_busy_rounded,
                  'Belum ada jadwal mendatang',
                  'Jadwal yang ditambahkan akan ditampilkan di sini.',
                )
              else
                ...upcoming
                    .take(3)
                    .map(
                      (schedule) => Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: _primaryTint,
                            child: Icon(
                              Icons.calendar_month_rounded,
                              color: _primary,
                            ),
                          ),
                          title: Text(
                            schedule.agenda ?? schedule.lokasi,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${_longDate(schedule.tglDateTime)} • ${schedule.lokasi}',
                          ),
                          onTap: () => setState(() => _tabIndex = 3),
                        ),
                      ),
                    ),
            ],
          ),
        ),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Tindak Lanjut Pemeriksaan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _tabIndex = 1),
                    child: const Text('Lihat daftar'),
                  ),
                ],
              ),
              const Text(
                'Anak yang belum memiliki catatan pemeriksaan bulan ini.',
                style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 8),
              ...pending.map(_pendingChildRow),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statCard(String title, String value, String subtitle, IconData icon) {
    return _card(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _primaryTint,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: _primary, size: 20),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              color: _ink,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 10, height: 1.25),
          ),
        ],
      ),
    );
  }

  Widget _pendingChildRow(_ChildRecord child) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  child.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'NIK ${child.nik}',
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () => _viewChild(child),
            style: OutlinedButton.styleFrom(
              foregroundColor: _primary,
              side: const BorderSide(color: _border),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 34),
            ),
            child: const Text('Lihat detail', style: TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _buildChildrenPage() {
    final provider = context.read<AnakProvider>();
    final query = _appliedSearch.trim().toLowerCase();
    final filtered = _children.where((child) {
      final matchesText =
          query.isEmpty ||
          child.name.toLowerCase().contains(query) ||
          child.nik.toLowerCase().contains(query) ||
          child.mother.toLowerCase().contains(query);
      final matchesGender =
          _genderFilter == 'Semua' || child.gender == _genderFilter;
      return matchesText && matchesGender;
    }).toList();

    return _pageScroll(
      children: [
        _pageHeader(
          eyebrow: 'DATA KEPENDUDUKAN',
          title: 'Kelola Data Anak',
          subtitle: 'Daftar anak yang terdaftar pada Posyandu Anda.',
        ),
        if (provider.status == AnakStatus.error)
          _errorBanner(
            'Data anak gagal dimuat: ${provider.errorMessage ?? 'Kesalahan tidak diketahui'}',
            provider.loadAnakList,
          ),
        if (provider.isLoading)
          const LinearProgressIndicator(color: _primary, minHeight: 2),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () => _editChild(),
              icon: const Icon(Icons.add_rounded, size: 19),
              label: const Text('Tambah Anak'),
              style: _primaryButtonStyle(),
            ),
          ],
        ),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filter & Pencarian',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              _fieldLabel('Cari nama, NIK, atau nama ibu'),
              TextField(
                controller: _searchController,
                onChanged: (value) => _searchDraft = value,
                decoration: _inputDecoration(
                  hint: 'Masukkan kata pencarian',
                  prefix: Icons.search_rounded,
                ),
              ),
              const SizedBox(height: 12),
              _fieldLabel('Jenis kelamin'),
              DropdownButtonFormField<String>(
                initialValue: _draftGender,
                decoration: _inputDecoration(),
                items: const ['Semua', 'Laki-laki', 'Perempuan']
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _draftGender = value);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        setState(() {
                          _appliedSearch = _searchDraft;
                          _genderFilter = _draftGender;
                        });
                        await provider.loadAnakList(
                          search: _appliedSearch.trim().isEmpty
                              ? null
                              : _appliedSearch.trim(),
                        );
                      },
                      style: _primaryButtonStyle(),
                      child: const Text('Terapkan'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchDraft = '';
                        _appliedSearch = '';
                        _draftGender = 'Semua';
                        _genderFilter = 'Semua';
                      });
                      provider.loadAnakList();
                    },
                    style: _outlineButtonStyle(),
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ],
          ),
        ),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Daftar Anak',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _pill('${_children.length} data'),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Informasi identitas dan tindakan untuk setiap data anak.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 10),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 22),
                  child: Center(
                    child: Text(
                      'Tidak ada data anak yang cocok.',
                      style: TextStyle(color: _muted),
                    ),
                  ),
                )
              else
                ...filtered.map(_childCard),
            ],
          ),
        ),
      ],
    );
  }

  Widget _childCard(_ChildRecord child) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _primaryTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.child_care_rounded,
                  color: _primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      child.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'NIK ${child.nik}',
                      style: const TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              _genderPill(child.gender),
            ],
          ),
          const SizedBox(height: 10),
          _detailLine(
            Icons.cake_outlined,
            '${_formatDate(child.birthDate)}  •  ${_age(child.birthDate)}',
          ),
          const SizedBox(height: 5),
          _detailLine(Icons.family_restroom_rounded, 'Ibu: ${child.mother}'),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _roundAction(
                Icons.visibility_outlined,
                const Color(0xFF2563EB),
                const Color(0xFFEFF6FF),
                () => _viewChild(child),
              ),
              const SizedBox(width: 8),
              _roundAction(
                Icons.edit_outlined,
                const Color(0xFFD97706),
                const Color(0xFFFEF3C7),
                () => _editChild(child),
              ),
              const SizedBox(width: 8),
              _roundAction(
                Icons.delete_outline_rounded,
                const Color(0xFFDC2626),
                const Color(0xFFFEE2E2),
                () => _deleteChild(child),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExaminationPage() {
    final provider = context.read<PemeriksaanProvider>();
    final anakProvider = context.read<AnakProvider>();
    final recentExams = _reportExams..sort((a, b) => b.date.compareTo(a.date));
    final visibleExams = recentExams;
    final hasRequiredValues =
        _selectedChild != null &&
        _dateController.text.isNotEmpty &&
        _weightController.text.trim().isNotEmpty &&
        _heightController.text.trim().isNotEmpty;
    return _pageScroll(
      children: [
        if (provider.status == PemeriksaanStatus.error)
          _errorBanner(
            'Pemeriksaan gagal dimuat: ${provider.errorMessage ?? 'Kesalahan tidak diketahui'}',
            provider.loadList,
          ),
        if (anakProvider.status == AnakStatus.error)
          _errorBanner(
            'Data balita gagal dimuat: ${anakProvider.errorMessage ?? 'Kesalahan tidak diketahui'}',
            anakProvider.loadAnakList,
          ),
        _card(
          radius: 16,
          borderColor: const Color(0xFFE5E7EB),
          child: Form(
            key: _examFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Data penimbangan',
                  style: TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tanda * menunjukkan data yang wajib diisi.',
                  style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                ),
                const SizedBox(height: 16),
                _examFieldLabel('Nama atau NIK balita'),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _childSearchController,
                        onChanged: (value) {
                          final query = value.trim().toLowerCase();
                          final matches = _children.where((child) {
                            return child.name.toLowerCase() == query ||
                                child.nik.toLowerCase() == query;
                          });
                          setState(() {
                            _selectedChild = matches.isEmpty
                                ? null
                                : matches.first;
                          });
                        },
                        decoration: _inputDecoration(
                          hint: 'Ketik nama atau pilih balita...',
                          suffix: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Color(0xFF6B7280),
                          ),
                          borderColor: const Color(0xFFE5E7EB),
                          focusColor: _scheduleBlue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _chooseChild,
                      style: FilledButton.styleFrom(
                        backgroundColor: _scheduleBlue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      child: const Text('Pilih balita'),
                    ),
                  ],
                ),
                const Divider(height: 28, color: Color(0xFFF3F4F6)),
                _examFieldLabel('Tanggal penimbangan', required: true),
                TextFormField(
                  controller: _dateController,
                  readOnly: true,
                  onTap: _selectExamDate,
                  decoration: _inputDecoration(
                    suffix: const Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: Color(0xFF6B7280),
                    ),
                    borderColor: const Color(0xFFE5E7EB),
                    focusColor: _scheduleBlue,
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Pilih tanggal' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _measurementField(
                        label: 'Berat badan',
                        hint: 'Contoh: 12,5',
                        suffix: 'kg',
                        controller: _weightController,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _measurementField(
                        label: 'Tinggi badan',
                        hint: 'Contoh: 85,0',
                        suffix: 'cm',
                        controller: _heightController,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        dividerColor: Colors.transparent,
                        splashColor: _scheduleBlueTint,
                      ),
                      child: ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        title: const Text(
                          'Data tambahan (opsional)',
                          style: TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        children: [
                          _measurementField(
                            label: 'Lingkar Kepala',
                            hint: 'Contoh: 45,0',
                            suffix: 'cm',
                            controller: _headController,
                            required: false,
                          ),
                          const SizedBox(height: 10),
                          _examFieldLabel('Catatan'),
                          TextFormField(
                            controller: _noteController,
                            maxLines: 3,
                            decoration: _inputDecoration(
                              hint: 'Catatan tambahan',
                              borderColor: const Color(0xFFE5E7EB),
                              focusColor: _scheduleBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pastikan berat dan tinggi diisi sesuai hasil pengukuran.',
                  style: TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: hasRequiredValues && !provider.isSaving
                        ? _saveExamination
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: _scheduleBlue,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: provider.isSaving
                          ? _scheduleBlue
                          : const Color(0xFFE5E7EB),
                      disabledForegroundColor: provider.isSaving
                          ? Colors.white
                          : const Color(0xFF6B7280),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    icon: provider.isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      provider.isSaving ? 'Menyimpan...' : 'Simpan penimbangan',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        _card(
          radius: 16,
          borderColor: const Color(0xFFE5E7EB),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Riwayat Penimbangan Terbaru',
                          style: TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Data penimbangan terbaru yang tercatat.',
                          style: TextStyle(
                            color: Color(0xFF6B7280),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _scheduleBlueTint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${visibleExams.length} ditampilkan',
                      style: const TextStyle(
                        color: _scheduleBlue,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: const [
                  Expanded(
                    flex: 3,
                    child: Text(
                      'BALITA',
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'TANGGAL',
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'BERAT',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'TINGGI',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (visibleExams.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: Text(
                      'Belum ada riwayat penimbangan.',
                      style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
                    ),
                  ),
                )
              else
                ...List.generate(visibleExams.length, (index) {
                  final exam = visibleExams[index];
                  return Column(
                    children: [
                      _examinationHistoryRow(exam),
                      if (index < visibleExams.length - 1)
                        const Divider(height: 1, color: Color(0xFFF3F4F6)),
                    ],
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _measurementField({
    required String label,
    required String hint,
    required String suffix,
    required TextEditingController controller,
    bool required = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _examFieldLabel(label, required: required),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: _inputDecoration(
            hint: hint,
            suffixText: suffix,
            borderColor: const Color(0xFFE5E7EB),
            focusColor: _scheduleBlue,
          ),
          onChanged: (_) => setState(() {}),
          validator: required
              ? (value) {
                  final normalized = value?.replaceAll(',', '.').trim() ?? '';
                  if (normalized.isEmpty) return 'Wajib diisi';
                  if (double.tryParse(normalized) == null) {
                    return 'Angka tidak valid';
                  }
                  return null;
                }
              : (value) {
                  final normalized = value?.replaceAll(',', '.').trim() ?? '';
                  if (normalized.isEmpty) return null;
                  return double.tryParse(normalized) == null
                      ? 'Angka tidak valid'
                      : null;
                },
        ),
      ],
    );
  }

  Widget _examFieldLabel(String label, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          text: label,
          style: const TextStyle(
            color: Color(0xFF111827),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          children: required
              ? const [
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: Colors.red),
                  ),
                ]
              : const [],
        ),
      ),
    );
  }

  Widget _examinationHistoryRow(_ExamRecord exam) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              exam.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF111827),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _historyDate(exam.date),
              maxLines: 1,
              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 10),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${exam.weight.replaceAll(',', '.')} kg',
              textAlign: TextAlign.right,
              maxLines: 1,
              style: const TextStyle(color: Color(0xFF374151), fontSize: 10),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '${exam.height.replaceAll(',', '.')} cm',
              textAlign: TextAlign.right,
              maxLines: 1,
              style: const TextStyle(color: Color(0xFF374151), fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSchedulePage() {
    final provider = context.read<JadwalProvider>();
    final immunizationProvider = context.read<ImunisasiProvider>();
    final daysInMonth = DateTime(
      _calendarMonth.year,
      _calendarMonth.month + 1,
      0,
    ).day;
    final monthAgendas =
        _agendas
            .where(
              (entry) =>
                  entry.tglDateTime.year == _calendarMonth.year &&
                  entry.tglDateTime.month == _calendarMonth.month,
            )
            .toList()
          ..sort((a, b) => a.tglDateTime.compareTo(b.tglDateTime));
    final selectedImmunizations = immunizationProvider.list.where((entry) {
      final date = DateTime.tryParse(entry.tglPemberian.split('T').first);
      return date != null &&
          date.year == _selectedDay.year &&
          date.month == _selectedDay.month &&
          date.day == _selectedDay.day;
    }).toList();
    final firstWeekday = DateTime(
      _calendarMonth.year,
      _calendarMonth.month,
      1,
    ).weekday;
    final cells = <int?>[
      ...List<int?>.filled(firstWeekday - 1, null),
      ...List<int?>.generate(daysInMonth, (index) => index + 1),
    ];
    final selectedAgenda = _selectedAgendaOn(_selectedDay);
    final today = DateUtils.dateOnly(DateTime.now());
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    return _pageScroll(
      children: [
        if (provider.status == JadwalStatus.error)
          _errorBanner(
            'Jadwal gagal dimuat: ${provider.errorMessage ?? 'Kesalahan tidak diketahui'}',
            provider.loadList,
          ),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: selectedAgenda == null
                    ? null
                    : () => _bukaWhatsApp(selectedAgenda),
                icon: const Icon(Icons.chat_rounded, size: 17),
                label: const Text(
                  'Kirim Pengingat WhatsApp',
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _scheduleGreen,
                  side: const BorderSide(color: _scheduleGreen),
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _addAgenda,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(
                  'Tambah Jadwal Baru',
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _scheduleBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        _card(
          radius: 16,
          borderColor: const Color(0xFFE5E7EB),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => _changeCalendarMonth(-1),
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      color: Color(0xFF111827),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          _monthName(_calendarMonth),
                          style: const TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Kalender pelayanan Posyandu',
                          style: TextStyle(
                            color: Color(0xFF6B7280),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _changeCalendarMonth(1),
                    icon: const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF111827),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              Row(
                children: [
                  const Spacer(),
                  SizedBox(
                    width: 156,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          _segmentButton('Bulan', !_showAgendaList),
                          _segmentButton('Agenda', _showAgendaList),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (!_showAgendaList) ...[
                Row(
                  children: ['SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB', 'MIN']
                      .map(
                        (day) => Expanded(
                          child: Center(
                            child: Text(
                              day,
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  itemCount: cells.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 3,
                    mainAxisExtent: 58,
                  ),
                  itemBuilder: (context, index) {
                    final day = cells[index];
                    if (day == null) return const SizedBox.shrink();
                    final date = DateTime(
                      _calendarMonth.year,
                      _calendarMonth.month,
                      day,
                    );
                    final isSelected =
                        _selectedDay.year == date.year &&
                        _selectedDay.month == date.month &&
                        _selectedDay.day == date.day;
                    final dayAgendas = _agendasOn(date);
                    return InkWell(
                      onTap: () => setState(() {
                        _selectedDay = date;
                        _selectedAgendaId = dayAgendas.isEmpty
                            ? null
                            : dayAgendas.first.idJadwal;
                      }),
                      borderRadius: BorderRadius.circular(9),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _scheduleBlueTint
                              : Colors.transparent,
                          border: Border.all(
                            color: isSelected
                                ? _scheduleBlue
                                : Colors.transparent,
                            width: isSelected ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$day',
                              style: TextStyle(
                                fontSize: 12,
                                color: isSelected
                                    ? _scheduleBlue
                                    : const Color(0xFF111827),
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                              ),
                            ),
                            if (dayAgendas.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              _calendarAgendaBadge(
                                dayAgendas.first.agenda ??
                                    dayAgendas.first.lokasi,
                              ),
                              if (dayAgendas.length > 1)
                                _calendarAgendaBadge(
                                  '+${dayAgendas.length - 1} agenda',
                                ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ] else ...[
                if (monthAgendas.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(18),
                      child: Text(
                        'Belum ada agenda pada bulan ini.',
                        style: TextStyle(color: _muted),
                      ),
                    ),
                  )
                else
                  ...monthAgendas.map(
                    (entry) => Material(
                      type: MaterialType.transparency,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          backgroundColor: _scheduleBlueTint,
                          child: Icon(
                            Icons.event_available,
                            color: _scheduleBlue,
                          ),
                        ),
                        title: Text(
                          entry.agenda ?? entry.lokasi,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${_longDate(entry.tglDateTime)} • ${entry.lokasi}',
                        ),
                        onTap: () => setState(() {
                          _selectedDay = entry.tglDateTime;
                          _selectedAgendaId = entry.idJadwal;
                          _showAgendaList = false;
                        }),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        _card(
          radius: 16,
          borderColor: const Color(0xFFE5E7EB),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DETAIL AGENDA TERPILIH',
                style: TextStyle(
                  color: _scheduleBlue,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _longDate(_selectedDay),
                style: const TextStyle(
                  color: Color(0xFF111827),
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                selectedAgenda?.namaPosyandu?.trim().isNotEmpty == true
                    ? selectedAgenda!.namaPosyandu!.trim()
                    : context.read<AuthProvider>().user?.namaPosyandu ??
                          'Posyandu Anda',
                style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13),
              ),
              const Divider(height: 24),
              if (selectedAgenda == null)
                _emptyState(
                  Icons.event_busy_rounded,
                  'Belum ada agenda pada tanggal ini',
                  'Pilih tanggal bertanda di kalender atau tambahkan jadwal baru.',
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Sesi Pelayanan: ${selectedAgenda.agenda?.trim().isNotEmpty == true ? selectedAgenda.agenda!.trim() : selectedAgenda.lokasi}',
                        style: const TextStyle(
                          color: Color(0xFF111827),
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (DateUtils.isSameDay(selectedAgenda.tglDateTime, today))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'Hari ini',
                          style: TextStyle(
                            color: Color(0xFF15803D),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  selectedAgenda.lokasi,
                  style: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.access_time_rounded,
                        color: _muted,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _scheduleTime(selectedAgenda) ??
                            'Jam pelayanan belum dicatat',
                        style: const TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Agenda pelayanan',
                  style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  selectedAgenda.agenda?.trim().isNotEmpty == true
                      ? selectedAgenda.agenda!.trim()
                      : 'Belum ada keterangan agenda.',
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Publikasi ke warga',
                        style: TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        'Status belum tersedia',
                        style: TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Bidan yang bertugas',
                  style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    selectedAgenda.namaBidan ?? 'Belum ditentukan',
                    style: const TextStyle(
                      color: Color(0xFF1E40AF),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: selectedAgenda == null
                          ? null
                          : () => _editAgenda(selectedAgenda),
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text('Ubah Jadwal'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF475569),
                        side: const BorderSide(color: Color(0xFFD1D5DB)),
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _tabIndex = 2),
                      icon: const Icon(Icons.fact_check_outlined, size: 17),
                      label: const Text('Absensi Balita'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF475569),
                        side: const BorderSide(color: Color(0xFFD1D5DB)),
                        minimumSize: const Size(0, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  onPressed: selectedAgenda == null
                      ? null
                      : () => _bukaWhatsApp(selectedAgenda),
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: const Text(
                    'Bagikan Jadwal',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _scheduleGreen,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFF86EFAC),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Layanan Imunisasi Tercatat',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Data pemberian dari Bidan pada ${_longDate(_selectedDay)}.',
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              if (selectedImmunizations.isEmpty)
                _emptyState(
                  Icons.vaccines_outlined,
                  immunizationProvider.status == ImunisasiStatus.error
                      ? 'Data imunisasi belum tersedia.'
                      : 'Belum ada data pemberian imunisasi dari Bidan pada tanggal ini.',
                  immunizationProvider.status == ImunisasiStatus.error
                      ? 'Tarik layar ke bawah untuk mencoba memuat ulang.'
                      : '',
                )
              else
                ...selectedImmunizations.map(
                  (entry) => Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: _primaryTint,
                        child: Icon(Icons.vaccines_outlined, color: _primary),
                      ),
                      title: Text(
                        entry.namaVaksin ?? 'Imunisasi',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(entry.namaBidan ?? 'Dicatat oleh Bidan'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _changeCalendarMonth(int offset) {
    final month = DateTime(_calendarMonth.year, _calendarMonth.month + offset);
    final lastDay = DateTime(month.year, month.month + 1, 0).day;
    setState(() {
      _calendarMonth = month;
      _selectedDay = DateTime(
        month.year,
        month.month,
        _selectedDay.day.clamp(1, lastDay).toInt(),
      );
    });
  }

  Widget _segmentButton(String label, bool active) {
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _showAgendaList = label == 'Agenda'),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: active
                ? const [
                    BoxShadow(
                      color: Color(0x120F172A),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? _primary : _muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReportPage() {
    final visibleExams = _reportExams.where((exam) {
      final afterStart =
          _reportStart == null ||
          !exam.date.isBefore(
            DateTime(
              _reportStart!.year,
              _reportStart!.month,
              _reportStart!.day,
            ),
          );
      final beforeEnd =
          _reportEnd == null ||
          !exam.date.isAfter(
            DateTime(_reportEnd!.year, _reportEnd!.month, _reportEnd!.day),
          );
      return afterStart && beforeEnd;
    }).toList();
    final examinedChildren = visibleExams.map((exam) => exam.nik).toSet();
    final visibleImmunizations = context.read<ImunisasiProvider>().list.where((
      entry,
    ) {
      final date = DateTime.tryParse(entry.tglPemberian.split('T').first);
      return date != null && _isWithinReportPeriod(date);
    }).length;
    final visibleSchedules = _agendas
        .where((entry) => _isWithinReportPeriod(entry.tglDateTime))
        .length;
    final reportSummary = _generatedReport?.ringkasan;
    final cards = [
      ('Balita Terdaftar', '${_children.length}', 'Seluruh anak di unit ini'),
      (
        'Pemeriksaan',
        '${reportSummary?.pemeriksaan?.total ?? visibleExams.length}',
        'Pada periode terpilih',
      ),
      (
        'Balita Diperiksa',
        '${reportSummary?.pemeriksaan?.totalAnak ?? examinedChildren.length}',
        'Anak unik diperiksa',
      ),
      (
        'Imunisasi',
        '${reportSummary?.imunisasi?.total ?? visibleImmunizations}',
        'Catatan pada periode ini',
      ),
      ('Jadwal Posyandu', '$visibleSchedules', 'Agenda pada periode ini'),
    ];
    final anakProvider = context.read<AnakProvider>();
    final examinationProvider = context.read<PemeriksaanProvider>();
    final scheduleProvider = context.read<JadwalProvider>();
    return _pageScroll(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _pageHeader(
                eyebrow: 'DATA ANAK POSYANDU',
                title: 'Laporan Posyandu',
              ),
            ),
            OutlinedButton.icon(
              onPressed: _showPrintPreview,
              icon: const Icon(Icons.print_outlined, size: 17),
              label: const Text('Cetak Laporan'),
              style: _outlineButtonStyle(color: _primary),
            ),
          ],
        ),
        if (_reportError != null)
          _errorBanner('Laporan gagal dibuat: $_reportError', () async {
            await _generateReport();
          }),
        if (anakProvider.status == AnakStatus.error)
          _errorBanner(
            'Data anak gagal dimuat: ${anakProvider.errorMessage ?? 'Kesalahan tidak diketahui'}',
            anakProvider.loadAnakList,
          ),
        if (examinationProvider.status == PemeriksaanStatus.error)
          _errorBanner(
            'Pemeriksaan gagal dimuat: ${examinationProvider.errorMessage ?? 'Kesalahan tidak diketahui'}',
            examinationProvider.loadList,
          ),
        if (scheduleProvider.status == JadwalStatus.error)
          _errorBanner(
            'Jadwal gagal dimuat: ${scheduleProvider.errorMessage ?? 'Kesalahan tidak diketahui'}',
            scheduleProvider.loadList,
          ),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Periode laporan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pilih tanggal mulai dan akhir untuk menampilkan atau mencetak laporan.',
                style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _datePickerField(
                      label: 'Tanggal mulai',
                      date: _draftReportStart,
                      onPicked: (value) => setState(() {
                        _draftReportStart = value;
                        _generatedReport = null;
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _datePickerField(
                      label: 'Tanggal akhir',
                      date: _draftReportEnd,
                      onPicked: (value) => setState(() {
                        _draftReportEnd = value;
                        _generatedReport = null;
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isGeneratingReport ? null : _generateReport,
                  style: _primaryButtonStyle(),
                  child: _isGeneratingReport
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Tampilkan'),
                ),
              ),
            ],
          ),
        ),
        GridView.builder(
          itemCount: cards.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 119,
          ),
          itemBuilder: (context, index) {
            final item = cards[index];
            return _card(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.$1,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    item.$2,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    item.$3,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 10),
                  ),
                ],
              ),
            );
          },
        ),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pemeriksaan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 3),
              Text(
                '${_reportStart == null ? '—' : _shortDate(_reportStart!)} - ${_reportEnd == null ? '—' : _shortDate(_reportEnd!)}',
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 10),
              if (visibleExams.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: Text(
                      'Tidak ada pemeriksaan pada periode ini.',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ),
                )
              else
                ...visibleExams.map(_reportExamCard),
            ],
          ),
        ),
      ],
    );
  }

  Widget _reportExamCard(_ExamRecord exam) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _shortDate(exam.date),
            style: const TextStyle(
              color: _primary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            exam.name,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          Text(
            'NIK ${exam.nik}',
            style: const TextStyle(color: _muted, fontSize: 10),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _measureReport('BB (kg)', exam.weight),
              _measureReport('TB (cm)', exam.height),
              _measureReport('LK (cm)', exam.headCircumference),
            ],
          ),
        ],
      ),
    );
  }

  Widget _measureReport(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _datePickerField({
    required String label,
    required DateTime? date,
    required ValueChanged<DateTime> onPicked,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        InkWell(
          onTap: () async {
            final value = await showDatePicker(
              context: context,
              initialDate: date ?? DateTime(2026, 12, 1),
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (value != null) onPicked(value);
          },
          child: InputDecorator(
            decoration: _inputDecoration(
              suffix: const Icon(Icons.calendar_today_outlined, size: 16),
            ),
            child: Text(
              date == null ? 'Pilih tanggal' : _shortDate(date),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _pageScroll({required List<Widget> children}) {
    return RefreshIndicator(
      color: _primary,
      onRefresh: _refreshAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < children.length; index++) ...[
              children[index],
              if (index != children.length - 1) const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }

  Widget _pageHeader({
    String? eyebrow,
    required String title,
    String? subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (eyebrow != null) ...[
            Text(
              eyebrow,
              style: const TextStyle(
                color: _primary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            title,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(color: _muted, fontSize: 13, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }

  Widget _card({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
    double radius = 18,
    Color borderColor = _border,
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: const TextStyle(
          color: _muted,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    String? hint,
    IconData? prefix,
    Widget? suffix,
    String? suffixText,
    Color borderColor = _border,
    Color focusColor = _primary,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
      prefixIcon: prefix == null ? null : Icon(prefix, size: 18, color: _muted),
      suffixIcon: suffix,
      suffixText: suffixText,
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: focusColor, width: 1.4),
      ),
    );
  }

  ButtonStyle _primaryButtonStyle({double minimumHeight = 42}) {
    return FilledButton.styleFrom(
      backgroundColor: _primary,
      foregroundColor: Colors.white,
      minimumSize: Size(0, minimumHeight),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
    );
  }

  ButtonStyle _outlineButtonStyle({Color color = _muted}) {
    return OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color == _muted ? _border : color),
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 11),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
    );
  }

  Widget _calendarAgendaBadge(String label) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 46),
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      decoration: BoxDecoration(
        color: const Color(0xFFDBEAFE),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: _scheduleBlue,
          fontSize: 6,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  String? _scheduleTime(JadwalModel agenda) {
    final match = RegExp(
      r'(?:T|\s)(\d{2}:\d{2})',
    ).firstMatch(agenda.tglKegiatan);
    return match?.group(1);
  }

  Widget _pill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _primaryTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _primary,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _genderPill(String gender) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: gender == 'Perempuan'
            ? const Color(0xFFFDF2F8)
            : const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        gender,
        style: TextStyle(
          color: gender == 'Perempuan'
              ? const Color(0xFFBE185D)
              : const Color(0xFF2563EB),
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _detailLine(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 15, color: _muted),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _roundAction(
    IconData icon,
    Color color,
    Color background,
    VoidCallback onTap,
  ) {
    return Material(
      color: background,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }

  Widget _emptyState(IconData icon, String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: _muted, size: 28),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 11, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }

  Widget _errorBanner(String message, Future<void> Function() retry) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF991B1B),
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ),
          TextButton(
            onPressed: retry,
            child: const Text(
              'Coba lagi',
              style: TextStyle(color: Color(0xFFDC2626), fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Anda perlu masuk kembali untuk mengakses Posyandu-In.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<AuthProvider>().logout();
      if (mounted) context.go('/login');
    }
  }

  Future<void> _viewChild(_ChildRecord child) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(child.name),
        content: Text(
          'NIK: ${child.nik}\nTanggal lahir: ${_formatDate(child.birthDate)}\nJenis kelamin: ${child.gender}\nNama ibu: ${child.mother}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _editChild([_ChildRecord? child]) async {
    final parentContext = context;
    final result = await showDialog<_ChildRecord>(
      context: parentContext,
      builder: (_) => _ChildEntryDialog(
        child: child,
        inputDecoration: _inputDecoration,
        formatDate: _formatDate,
      ),
    );
    if (result == null || !mounted || !parentContext.mounted) return;
    final provider = parentContext.read<AnakProvider>();
    final success = child == null
        ? await provider.tambahAnak(
            nikAnak: result.nik,
            namaAnak: result.name,
            namaIbu: result.mother,
            tglLahir: _isoDate(result.birthDate),
            jenisKelamin: result.gender == 'Laki-laki' ? 'L' : 'P',
            namaAyah: result.father,
            alamat: result.address,
          )
        : await provider.updateAnak(
            nikAnak: child.nik,
            namaAnak: result.name,
            namaIbu: result.mother,
            tglLahir: _isoDate(result.birthDate),
            jenisKelamin: result.gender == 'Laki-laki' ? 'L' : 'P',
            namaAyah: result.father,
          );
    if (!mounted || !parentContext.mounted) return;
    if (!success) {
      _showMessage(
        provider.errorMessage ?? 'Data anak gagal disimpan.',
        scaffoldContext: parentContext,
      );
      return;
    }
    await provider.loadAnakList(
      search: _appliedSearch.isEmpty ? null : _appliedSearch,
    );
    if (!mounted || !parentContext.mounted) return;
    _showMessage(
      provider.successMessage ?? 'Data anak tersimpan.',
      scaffoldContext: parentContext,
    );
  }

  Future<void> _deleteChild(_ChildRecord child) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus data anak?'),
        content: Text('Data ${child.name} akan dihapus dari daftar.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Color(0xFFDC2626)),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final provider = context.read<AnakProvider>();
      final success = await provider.hapusAnak(child.nik);
      if (mounted) {
        _showMessage(
          success
              ? provider.successMessage ?? 'Data anak berhasil dihapus.'
              : provider.errorMessage ?? 'Data anak gagal dihapus.',
        );
      }
    }
  }

  Future<void> _chooseChild() async {
    final child = await showModalBottomSheet<_ChildRecord>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Pilih balita',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            ..._children.map(
              (child) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: _primaryTint,
                  child: Icon(Icons.child_care_rounded, color: _primary),
                ),
                title: Text(
                  child.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(child.nik),
                onTap: () => Navigator.pop(context, child),
              ),
            ),
          ],
        ),
      ),
    );
    if (child != null && mounted) {
      setState(() => _selectedChild = child);
      _childSearchController.text = child.name;
    }
  }

  Future<void> _selectExamDate() async {
    final parsed = _parseDate(_dateController.text) ?? DateTime(2026, 12, 9);
    final date = await showDatePicker(
      context: context,
      initialDate: parsed,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: _scheduleBlue),
        ),
        child: child!,
      ),
    );
    if (date != null) {
      setState(() => _dateController.text = _numericDate(date));
    }
  }

  Future<void> _saveExamination() async {
    if (_selectedChild == null) {
      _showMessage('Pilih balita terlebih dahulu.');
      return;
    }
    if (!_examFormKey.currentState!.validate()) return;
    final child = _selectedChild!;
    final date = _parseDate(_dateController.text) ?? DateTime.now();
    final provider = context.read<PemeriksaanProvider>();
    final success = await provider.catat(
      nikAnak: child.nik,
      tglPeriksa: _isoDate(date),
      beratBadan: _parseMeasurement(_weightController.text),
      tinggiBadan: _parseMeasurement(_heightController.text),
      lingkarKepala: _headController.text.trim().isEmpty
          ? 0
          : _parseMeasurement(_headController.text),
      keluhan: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
    );
    if (!mounted) return;
    if (!success) {
      _showMessage(provider.errorMessage ?? 'Pemeriksaan gagal disimpan.');
      return;
    }
    setState(() {
      _weightController.clear();
      _heightController.clear();
      _headController.clear();
      _noteController.clear();
      _selectedChild = null;
      _childSearchController.clear();
    });
    await Future.wait([
      context.read<DashboardProvider>().loadKader(),
      context.read<PemeriksaanProvider>().loadList(),
    ]);
    if (mounted) {
      _showMessage(provider.successMessage ?? 'Pemeriksaan berhasil dicatat.');
    }
  }

  double _parseMeasurement(String value) =>
      double.parse(value.trim().replaceAll(',', '.'));

  Future<void> _showAgendaForm({JadwalModel? agenda}) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TambahJadwalBottomSheet(
        title: agenda == null ? 'Tambah Jadwal Baru' : 'Ubah Jadwal',
        saveButtonLabel: agenda == null ? 'Simpan Jadwal' : 'Simpan Perubahan',
        initialDate: agenda?.tglDateTime ?? _selectedDay,
        initialLocation:
            agenda?.lokasi ??
            context.read<AuthProvider>().user?.namaPosyandu ??
            '',
        initialKeterangan: agenda?.agenda,
        onSave: (tanggal, lokasi, keterangan) async {
          final provider = context.read<JadwalProvider>();
          final success = agenda == null
              ? await provider.buat(
                  tglKegiatan: _isoDate(tanggal),
                  lokasi: lokasi,
                  agenda: keterangan,
                )
              : await provider.update(
                  idJadwal: agenda.idJadwal,
                  tglKegiatan: _isoDate(tanggal),
                  lokasi: lokasi,
                  agenda: keterangan,
                );
          if (!mounted) return false;
          if (!success) {
            _showMessage(
              provider.errorMessage ??
                  (agenda == null
                      ? 'Jadwal gagal disimpan.'
                      : 'Jadwal gagal diperbarui.'),
            );
            return false;
          }
          await provider.loadList();
          if (!mounted) return false;
          final selectedId = agenda?.idJadwal ??
              (provider.list.isNotEmpty ? provider.list.first.idJadwal : null);
          setState(() {
            _selectedDay = DateUtils.dateOnly(tanggal);
            _calendarMonth = DateTime(tanggal.year, tanggal.month);
            _selectedAgendaId = selectedId;
          });
          _showMessage(
            provider.successMessage ??
                (agenda == null
                    ? 'Jadwal berhasil disimpan.'
                    : 'Jadwal berhasil diperbarui.'),
          );
          return true;
        },
      ),
    );
  }

  Future<void> _addAgenda() => _showAgendaForm();

  Future<void> _editAgenda(JadwalModel agenda) =>
      _showAgendaForm(agenda: agenda);

  List<JadwalModel> _agendasOn(DateTime date) => _agendas.where((agenda) {
    final scheduled = agenda.tglDateTime;
    return scheduled.year == date.year &&
        scheduled.month == date.month &&
        scheduled.day == date.day;
  }).toList()..sort((a, b) => a.tglDateTime.compareTo(b.tglDateTime));

  JadwalModel? _selectedAgendaOn(DateTime date) {
    final agendas = _agendasOn(date);
    for (final agenda in agendas) {
      if (agenda.idJadwal == _selectedAgendaId) return agenda;
    }
    return agendas.isEmpty ? null : agendas.first;
  }

  Future<void> _bukaWhatsApp(JadwalModel agenda) async {
    final namaPosyandu = agenda.namaPosyandu?.trim().isNotEmpty == true
        ? agenda.namaPosyandu!.trim()
        : context.read<AuthProvider>().user?.namaPosyandu ?? 'Posyandu Anda';
    final namaBidan = agenda.namaBidan?.trim().isNotEmpty == true
        ? agenda.namaBidan!.trim()
        : 'Belum ditentukan';
    final keterangan = agenda.agenda?.trim().isNotEmpty == true
        ? agenda.agenda!.trim()
        : 'Belum dicantumkan';
    final pesan = [
      'Halo Ayah/Bunda, berikut pengingat jadwal Posyandu:',
      '📅 Tanggal: ${_longDate(agenda.tglDateTime)}',
      '📍 Lokasi: $namaPosyandu',
      '📋 Agenda: $keterangan',
      '👩‍⚕️ Bidan: $namaBidan',
      'Mohon kehadirannya tepat waktu. Terima kasih!',
    ].join('\n');
    final encodedPesan = Uri.encodeComponent(pesan);
    final waUri = Uri.parse('whatsapp://send?text=$encodedPesan');
    final webUri = Uri.parse('https://wa.me/?text=$encodedPesan');
    String? launchError;
    try {
      final opened = await launchUrl(
        waUri,
        mode: LaunchMode.externalApplication,
      );
      if (opened || !mounted) return;
    } on PlatformException catch (error) {
      launchError = error.message;
    }

    if (!mounted) return;
    try {
      final opened = await launchUrl(
        webUri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened) {
        _showMessage(
          launchError ??
              'WhatsApp maupun tautan web tidak dapat dibuka pada perangkat ini.',
        );
      }
    } on PlatformException catch (error) {
      _showMessage(
        error.message ??
            launchError ??
            'WhatsApp maupun tautan web tidak dapat dibuka pada perangkat ini.',
      );
    }
  }

  Future<bool> _generateReport() async {
    final start = _draftReportStart;
    final end = _draftReportEnd;
    if (start == null || end == null) {
      _showMessage('Tanggal mulai dan akhir wajib dipilih.');
      return false;
    }
    if (start.isAfter(end)) {
      _showMessage('Tanggal mulai harus sebelum tanggal akhir.');
      return false;
    }
    setState(() {
      _isGeneratingReport = true;
      _reportError = null;
    });
    try {
      final report = await _laporanService.buatLaporan(
        jenis: 'Gabungan',
        periodeAwal: _isoDate(start),
        periodeAkhir: _isoDate(end),
      );
      if (!mounted) return false;
      setState(() {
        _reportStart = start;
        _reportEnd = end;
        _generatedReport = report;
        _isGeneratingReport = false;
      });
      _showMessage('Laporan berhasil dibuat (ID ${report.idLaporan}).');
      return true;
    } catch (error) {
      if (!mounted) return false;
      setState(() {
        _reportError = error.toString().replaceFirst('Exception: ', '');
        _isGeneratingReport = false;
      });
      _showMessage('Laporan gagal dibuat: $_reportError');
      return false;
    }
  }

  bool _isWithinReportPeriod(DateTime date) {
    final start = _reportStart;
    final end = _reportEnd;
    final afterStart =
        start == null ||
        !date.isBefore(DateTime(start.year, start.month, start.day));
    final beforeEnd =
        end == null || !date.isAfter(DateTime(end.year, end.month, end.day));
    return afterStart && beforeEnd;
  }

  Future<void> _showPrintPreview() async {
    final matchesAppliedPeriod =
        _generatedReport != null &&
        _generatedReport!.periodeAwal == _isoDate(_draftReportStart!) &&
        _generatedReport!.periodeAkhir == _isoDate(_draftReportEnd!);
    if (!matchesAppliedPeriod && !await _generateReport()) return;
    if (!mounted || _generatedReport == null) return;
    final report = _generatedReport!;
    final start = _reportStart;
    final end = _reportEnd;
    if (start == null || end == null) {
      _showMessage('Periode laporan belum tersedia.');
      return;
    }

    final examinations = _reportExams
        .where((exam) => _isWithinReportPeriod(exam.date))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final immunizations = context
        .read<ImunisasiProvider>()
        .list
        .where((entry) {
          final date = DateTime.tryParse(entry.tglPemberian.split('T').first);
          return date != null && _isWithinReportPeriod(date);
        })
        .length;
    final summary = report.ringkasan;
    final examinedChildCount = examinations.map((exam) => exam.nik).toSet().length;
    final authName = context.read<AuthProvider>().user?.namaPosyandu?.trim();
    final dashboardName = context
        .read<DashboardProvider>()
        .kaderData
        ?.namaPosyandu
        .trim();
    final posyanduName = authName?.isNotEmpty == true
        ? authName!
        : dashboardName?.isNotEmpty == true
        ? dashboardName!
        : 'Posyandu';
    final records = examinations
        .map(
          (exam) => LaporanPemeriksaanPdfItem(
            tanggal: exam.date,
            namaBalita: exam.name,
            beratBadan: exam.weight,
            tinggiBadan: exam.height,
            status: exam.status,
          ),
        )
        .toList();
    final pdfFileName =
        'Laporan_Posyandu_${_isoDate(start)}_${_isoDate(end)}.pdf';

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _LaporanPdfPreviewPage(
          pdfFileName: pdfFileName,
          buildPdf: (_) => generateLaporanPdf(
            namaPosyandu: posyanduName,
            periodeAwal: start,
            periodeAkhir: end,
            totalBalita: _children.length,
            jumlahKunjungan:
                summary?.pemeriksaan?.total ?? examinations.length,
            balitaDiperiksa:
                summary?.pemeriksaan?.totalAnak ?? examinedChildCount,
            jumlahImunisasi: summary?.imunisasi?.total ?? immunizations,
            pemeriksaan: records,
          ),
        ),
      ),
    );
  }

  void _showMessage(String message, {BuildContext? scaffoldContext}) {
    final targetContext = scaffoldContext ?? context;
    if (!targetContext.mounted) return;
    ScaffoldMessenger.of(targetContext).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  String _age(DateTime birthDate) {
    final now = DateTime.now();
    var months = (now.year - birthDate.year) * 12 + now.month - birthDate.month;
    if (now.day < birthDate.day) months--;
    if (months < 12) return '$months Bulan';
    final years = months ~/ 12;
    final remainingMonths = months % 12;
    if (remainingMonths == 0) return '$years Tahun';
    return '$years Tahun $remainingMonths Bulan';
  }

  String _formatDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';

  String _shortDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')} ${_months[date.month - 1].substring(0, 3)} ${date.year}';

  String _historyDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  String _longDate(DateTime date) {
    const weekdays = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    return '${weekdays[date.weekday - 1]}, ${date.day.toString().padLeft(2, '0')} ${_months[date.month - 1]} ${date.year}';
  }

  String _monthName(DateTime date) => '${_months[date.month - 1]} ${date.year}';

  String _numericDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  String _isoDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  _ChildRecord _childRecordFromModel(AnakModel child) {
    final raw = child.tglLahir.trim();
    final parsed = DateTime.tryParse(raw);
    final local = (parsed ?? DateTime.now()).toLocal();
    return _ChildRecord(
      nik: child.nikAnak,
      name: child.namaAnak,
      birthDate: DateTime(local.year, local.month, local.day),
      gender: child.jenisKelaminLabel,
      mother: child.namaIbu ?? '—',
      father: child.namaAyah,
      address: child.alamat ?? '',
    );
  }

  _ExamRecord _examRecordFromModel(PemeriksaanModel examination) {
    final raw = examination.tglPeriksa.trim();
    final parsed = DateTime.tryParse(raw);
    final local = (parsed ?? DateTime.now()).toLocal();
    return _ExamRecord(
      date: DateTime(local.year, local.month, local.day),
      nik: examination.nikAnak,
      name: _examinationChildName(examination),
      weight: _localizedMeasurement(examination.beratBadan),
      height: _localizedMeasurement(examination.tinggiBadan),
      headCircumference: _localizedMeasurement(examination.lingkarKepala),
      status: examination.statusValidasi,
    );
  }

  String _examinationChildName(PemeriksaanModel examination) {
    final responseName = examination.namaAnak?.trim();
    if (responseName?.isNotEmpty == true) return responseName!;
    for (final child in context.read<AnakProvider>().anakList) {
      if (child.nikAnak == examination.nikAnak) return child.namaAnak;
    }
    return examination.nikAnak;
  }

  String _localizedMeasurement(double? value) =>
      value == null ? '—' : value.toStringAsFixed(1).replaceAll('.', ',');

  DateTime? _parseDate(String value) {
    final parts = value.split('/');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  static const List<String> _months = [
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
}

class _ChildEntryDialog extends StatefulWidget {
  const _ChildEntryDialog({
    required this.child,
    required this.inputDecoration,
    required this.formatDate,
  });

  final _ChildRecord? child;
  final InputDecoration Function({String? hint}) inputDecoration;
  final String Function(DateTime date) formatDate;

  @override
  State<_ChildEntryDialog> createState() => _ChildEntryDialogState();
}

class _ChildEntryDialogState extends State<_ChildEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _nikController;
  late final TextEditingController _motherController;
  late final TextEditingController _fatherController;
  late final TextEditingController _addressController;
  late String _gender;
  late DateTime _birthDate;

  bool get _isEditMode => widget.child != null;

  @override
  void initState() {
    super.initState();
    final child = widget.child;
    _nameController = TextEditingController(text: child?.name ?? '');
    _nikController = TextEditingController(text: child?.nik ?? '');
    _motherController = TextEditingController(text: child?.mother ?? '');
    _fatherController = TextEditingController(text: child?.father ?? '');
    _addressController = TextEditingController(text: child?.address ?? '');
    _gender = child?.gender ?? 'Laki-laki';
    _birthDate = child?.birthDate ?? DateTime(2024, 1, 1);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nikController.dispose();
    _motherController.dispose();
    _fatherController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (!mounted || picked == null) return;
    setState(() => _birthDate = picked);
  }

  void _submit() {
    if (!mounted || !_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      _ChildRecord(
        nik: _nikController.text.trim(),
        name: _nameController.text.trim(),
        birthDate: _birthDate,
        gender: _gender,
        mother: _motherController.text.trim(),
        father: _fatherController.text.trim(),
        address: _addressController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditMode ? 'Edit Data Anak' : 'Tambah Anak'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: widget.inputDecoration(hint: 'Nama anak'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama wajib diisi'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nikController,
                enabled: !_isEditMode,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(16),
                ],
                maxLength: 16,
                decoration: widget
                    .inputDecoration(hint: 'NIK anak')
                    .copyWith(counterText: ''),
                validator: (value) {
                  final nik = value?.trim() ?? '';
                  if (nik.isEmpty) return 'NIK wajib diisi';
                  if (nik.length != 16) return 'NIK harus tepat 16 digit';
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _motherController,
                decoration: widget.inputDecoration(hint: 'Nama ibu'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama ibu wajib diisi'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _fatherController,
                decoration: widget.inputDecoration(hint: 'Nama ayah'),
              ),
              if (!_isEditMode) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller: _addressController,
                  maxLines: 2,
                  decoration: widget.inputDecoration(hint: 'Alamat domisili'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Alamat wajib diisi'
                      : null,
                ),
              ],
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _gender,
                decoration: widget.inputDecoration(),
                items: const ['Laki-laki', 'Perempuan']
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _gender = value);
                },
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _pickBirthDate,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text('Lahir ${widget.formatDate(_birthDate)}'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            if (!mounted) return;
            Navigator.of(context).pop();
          },
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}

class _ChildRecord {
  const _ChildRecord({
    required this.nik,
    required this.name,
    required this.birthDate,
    required this.gender,
    required this.mother,
    required this.father,
    this.address = '',
  });

  final String nik;
  final String name;
  final DateTime birthDate;
  final String gender;
  final String mother;
  final String father;
  final String address;
}

class _ExamRecord {
  const _ExamRecord({
    required this.date,
    required this.nik,
    required this.name,
    required this.weight,
    required this.height,
    required this.headCircumference,
    required this.status,
  });

  final DateTime date;
  final String nik;
  final String name;
  final String weight;
  final String height;
  final String headCircumference;
  final String status;
}

class _LaporanPdfPreviewPage extends StatelessWidget {
  const _LaporanPdfPreviewPage({
    required this.pdfFileName,
    required this.buildPdf,
  });

  final String pdfFileName;
  final Future<Uint8List> Function(PdfPageFormat format) buildPdf;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pratinjau Laporan')),
    body: PdfPreview(pdfFileName: pdfFileName, build: buildPdf),
  );
}
