// lib/features/bidan_konsultasi/screens/bidan_konsultasi_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/bidan_konsultasi_model.dart';
import '../providers/bidan_konsultasi_provider.dart';

const Color _primary = Color(0xFF2563EB);
const Color _primaryDark = Color(0xFF1D4ED8);
const Color _textDark = Color(0xFF1E293B);
const Color _textGrey = Color(0xFF64748B);
const Color _background = Color(0xFFF8FAFC);
const Color _cardWhite = Color(0xFFFFFFFF);
const Color _border = Color(0xFFF1F5F9);

String _formatTanggal(String? value, {bool withTime = false}) {
  if (value == null || value.isEmpty) return '-';
  try {
    final dt = DateTime.parse(value).toLocal();
    final tanggal =
        '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    if (!withTime) return tanggal;
    return '$tanggal '
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  } catch (_) {
    return value;
  }
}

/// Tab Konsultasi pada dashboard Bidan.
class BidanKonsultasiTab extends StatefulWidget {
  const BidanKonsultasiTab({super.key});

  @override
  State<BidanKonsultasiTab> createState() => _BidanKonsultasiTabState();
}

class _BidanKonsultasiTabState extends State<BidanKonsultasiTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BidanKonsultasiProvider>().loadList();
    });
  }

  Future<void> _bukaKonsultasi(BidanKonsultasi konsultasi) async {
    final navigator = Navigator.of(context);
    await navigator.push(
      MaterialPageRoute(
        builder: (_) => BidanKonsultasiChatScreen(konsultasi: konsultasi),
      ),
    );
  }

  Future<void> _terima(BidanKonsultasi konsultasi) async {
    final provider = context.read<BidanKonsultasiProvider>();
    final berhasil = await provider.accept(konsultasi.id);

    if (!mounted) return;

    if (!berhasil) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Gagal menerima konsultasi.'),
          backgroundColor: const Color(0xFFDC3545),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Konsultasi diterima.')),
    );

    final diterima = provider.aktif;
    if (diterima != null) {
      await _bukaKonsultasi(diterima);
      if (mounted) provider.loadList(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BidanKonsultasiProvider>(
      builder: (context, provider, _) {
        return RefreshIndicator(
          color: _primary,
          onRefresh: () => provider.loadList(silent: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            children: [
              const Text(
                'Posyandu-In',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _primary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Konsultasi',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: _textDark,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Kelola pengajuan konsultasi dari orang tua pada Posyandu Anda.',
                style: TextStyle(fontSize: 13, color: _textGrey),
              ),
              const SizedBox(height: 16),
              if (provider.errorMessage != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFECEC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    provider.errorMessage!,
                    style: const TextStyle(color: Color(0xFFDC3545)),
                  ),
                ),
              if (provider.isLoading && !provider.hasData)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: CircularProgressIndicator(color: _primary),
                  ),
                )
              else ...[
                if (provider.aktif != null) ...[
                  _buildAktifCard(provider.aktif!),
                  const SizedBox(height: 16),
                ],
                if (provider.menunggu.isNotEmpty) ...[
                  const Text(
                    'Menunggu Diterima',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...provider.menunggu.map(_buildMenungguItem),
                  const SizedBox(height: 8),
                ],
                if (provider.aktif == null && provider.menunggu.isEmpty)
                  _buildEmpty(),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildAktifCard(BidanKonsultasi konsultasi) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFBFDBFE)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A64748B),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'KONSULTASI SEDANG DILAYANI',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: _primaryDark,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            konsultasi.namaAnak,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Diminta: ${_formatTanggal(konsultasi.dimintaAt, withTime: true)}',
            style: const TextStyle(fontSize: 12, color: _textGrey),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _bukaKonsultasi(konsultasi),
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
              label: const Text('Lanjutkan Percakapan'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenungguItem(BidanKonsultasi konsultasi) {
    final provider = context.watch<BidanKonsultasiProvider>();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0864748B),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: _primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  konsultasi.namaAnak,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _textDark,
                  ),
                ),
                Text(
                  'Diminta: ${_formatTanggal(konsultasi.dimintaAt, withTime: true)}',
                  style: const TextStyle(fontSize: 12, color: _textGrey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: provider.isActing
                ? null
                : () => _terima(konsultasi),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              minimumSize: const Size(0, 36),
            ),
            child: const Text('Terima', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0864748B),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: const Column(
        children: [
          Icon(Icons.forum_outlined, color: _textGrey, size: 40),
          SizedBox(height: 10),
          Text(
            'Belum ada konsultasi masuk',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _textDark,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Pengajuan Live Chat dari orang tua akan tampil di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: _textGrey),
          ),
        ],
      ),
    );
  }
}

/// Halaman percakapan Live Chat Bidan.
class BidanKonsultasiChatScreen extends StatefulWidget {
  final BidanKonsultasi konsultasi;

  const BidanKonsultasiChatScreen({super.key, required this.konsultasi});

  @override
  State<BidanKonsultasiChatScreen> createState() =>
      _BidanKonsultasiChatScreenState();
}

class _BidanKonsultasiChatScreenState
    extends State<BidanKonsultasiChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  int _lastMessageCount = 0;
  late final BidanKonsultasiProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<BidanKonsultasiProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ok = await _provider.openDetail(widget.konsultasi.id);
      if (!mounted) return;
      if (ok) {
        _provider.startPolling(widget.konsultasi.id);
      }
    });
  }

  @override
  void dispose() {
    _provider.resetDetail();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _kirim() async {
    final provider = context.read<BidanKonsultasiProvider>();
    final text = _controller.text;
    if (text.trim().isEmpty || provider.isSending) return;

    _controller.clear();
    final berhasil = await provider.sendMessage(widget.konsultasi.id, text);

    if (!mounted) return;
    if (!berhasil) {
      _controller.text = text;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Gagal mengirim pesan.'),
          backgroundColor: const Color(0xFFDC3545),
        ),
      );
    }
  }

  Future<void> _akhiri() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Akhiri Konsultasi'),
        content: const Text(
          'Yakin ingin mengakhiri sesi Live Chat ini? Orang tua tidak dapat '
          'lagi mengirim pesan pada sesi tersebut.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Akhiri',
              style: TextStyle(color: Color(0xFFDC3545)),
            ),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    final provider = context.read<BidanKonsultasiProvider>();
    final berhasil = await provider.endConsultation(widget.konsultasi.id);

    if (!mounted) return;
    if (berhasil) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Gagal mengakhiri konsultasi.'),
          backgroundColor: const Color(0xFFDC3545),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BidanKonsultasiProvider>(
      builder: (context, provider, _) {
        final detail = provider.detail;
        final messages = detail?.messages ?? <KonsultasiPesan>[];

        if (messages.length != _lastMessageCount) {
          _lastMessageCount = messages.length;
          _scrollToBottom();
        }

        return Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            title: Column(
              children: [
                Text(detail?.namaAnak ?? widget.konsultasi.namaAnak),
                const Text(
                  'Live Chat Bidan',
                  style: TextStyle(fontSize: 11, color: _textGrey),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: provider.isActing ? null : _akhiri,
                child: const Text(
                  'Akhiri',
                  style: TextStyle(
                    color: Color(0xFFDC3545),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: detail == null
                    ? const Center(
                        child: CircularProgressIndicator(color: _primary),
                      )
                    : ListView(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        children: [
                          _buildInfoAnak(detail),
                          const SizedBox(height: 12),
                          if (provider.errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                provider.errorMessage!,
                                style: const TextStyle(
                                  color: Color(0xFFDC3545),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          if (messages.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 32),
                              child: Center(
                                child: Text(
                                  'Belum ada pesan. Mulai percakapan dengan orang tua.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: _textGrey,
                                  ),
                                ),
                              ),
                            )
                          else
                            ...messages.map(_buildBubble),
                          const SizedBox(height: 8),
                        ],
                      ),
              ),
              _buildInputBar(provider),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoAnak(BidanKonsultasiDetail detail) {
    final terakhir = detail.pemeriksaanTerakhir;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0864748B),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            detail.namaAnak,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${detail.umurFormat} • ${detail.jenisKelamin} • '
            '${detail.namaPosyandu}',
            style: const TextStyle(fontSize: 12, color: _textGrey),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(
                Icons.monitor_weight_outlined,
                'BB terakhir: '
                '${terakhir?['berat_badan'] ?? '-'} kg',
              ),
              _chip(
                Icons.height_rounded,
                'TB terakhir: '
                '${terakhir?['tinggi_badan'] ?? '-'} cm',
              ),
              _chip(
                Icons.insights_outlined,
                'Prediksi: ${detail.prediksiLabel}',
              ),
            ],
          ),
          if (detail.riwayatPemeriksaan.isNotEmpty) ...[
            const SizedBox(height: 4),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              title: const Text(
                'Riwayat Pemeriksaan',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _textDark,
                ),
              ),
              children: detail.riwayatPemeriksaan.map((item) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _formatTanggal(item['tgl_periksa'] as String?),
                          style: const TextStyle(
                            fontSize: 12,
                            color: _textGrey,
                          ),
                        ),
                      ),
                      Text(
                        '${item['berat_badan'] ?? '-'} kg / '
                        '${item['tinggi_badan'] ?? '-'} cm',
                        style: const TextStyle(
                          fontSize: 12,
                          color: _textDark,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: _textGrey),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: _textDark),
          ),
        ],
      ),
    );
  }

  Widget _buildBubble(KonsultasiPesan pesan) {
    final isBidan = pesan.isBidan;
    final waktu = _formatTanggal(pesan.createdAt, withTime: true);

    return Align(
      alignment: isBidan ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: isBidan ? _primary : _cardWhite,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: Radius.circular(isBidan ? 12 : 2),
            bottomRight: Radius.circular(isBidan ? 2 : 12),
          ),
          border: isBidan ? null : Border.all(color: _border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (pesan.hasText)
              Text(
                pesan.isi!,
                style: TextStyle(
                  fontSize: 13,
                  color: isBidan ? Colors.white : _textDark,
                ),
              ),
            if (pesan.lampiran.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: pesan.hasText ? 4 : 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.attach_file_rounded,
                      size: 13,
                      color: isBidan ? Colors.white70 : _textGrey,
                    ),
                    const SizedBox(width: 2),
                    Flexible(
                      child: Text(
                        pesan.lampiran.map((a) => a.namaAsli).join(', '),
                        style: TextStyle(
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                          color: isBidan ? Colors.white70 : _textGrey,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 2),
            Text(
              waktu,
              style: TextStyle(
                fontSize: 9,
                color: isBidan ? Colors.white70 : _textGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar(BidanKonsultasiProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: _cardWhite,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _kirim(),
                decoration: InputDecoration(
                  hintText: 'Tulis balasan untuk orang tua...',
                  hintStyle: const TextStyle(fontSize: 13, color: _textGrey),
                  filled: true,
                  fillColor: _background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _border),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 44,
              height: 44,
              child: ElevatedButton(
                onPressed: provider.isSending ? null : _kirim,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: provider.isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
