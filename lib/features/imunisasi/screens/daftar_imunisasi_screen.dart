// lib/features/imunisasi/screens/daftar_imunisasi_screen.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/imunisasi_model.dart';
import '../providers/imunisasi_provider.dart';

class DaftarImunisasiScreen extends StatefulWidget {
  const DaftarImunisasiScreen({super.key});

  @override
  State<DaftarImunisasiScreen> createState() => _DaftarImunisasiScreenState();
}

class _DaftarImunisasiScreenState extends State<DaftarImunisasiScreen> {
  static const Color _primary    = Color(0xFF155DFC);
  static const Color _textDark   = Color(0xFF1E293B);
  static const Color _textGrey   = Color(0xFF64748B);
  static const Color _background = Color(0xFFF7F9FC);
  static const Color _cardWhite  = Color(0xFFFFFFFF);
  static const Color _border     = Color(0xFFE2E8F0);
  static const Color _inputBg    = Color(0xFFF1F5F9);

  String? _searchQuery;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ImunisasiProvider>().loadList();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String value) {
    setState(() => _searchQuery = value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      context.read<ImunisasiProvider>().loadList(
        search: value.isEmpty ? null : value,
      );
    });
  }

  String _formatTanggal(String tgl) {
    try {
      final dt = DateTime.parse(tgl);
      return '${dt.day.toString().padLeft(2, '0')}/'
          '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    } catch (_) {
      return tgl;
    }
  }

  Widget _buildImunisasiItem(ImunisasiModel imunisasi) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF0EBFF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.vaccines_outlined,
                color: _primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(imunisasi.namaAnak ?? imunisasi.nikAnak ?? '-',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _textDark)),
                const SizedBox(height: 2),
                Text(imunisasi.nikAnak ?? '-',
                    style: const TextStyle(fontSize: 11, color: _textGrey)),
                const SizedBox(height: 4),
                Text(imunisasi.namaVaksin ?? '-',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _textDark)),
                const SizedBox(height: 2),
                Text(
                  '${_formatTanggal(imunisasi.tglPemberian)}'
                  '${imunisasi.namaPosyandu != null ? ' • ${imunisasi.namaPosyandu}' : ''}',
                  style: const TextStyle(fontSize: 12, color: _textGrey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF0EBFF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              imunisasi.urutanDosis != null
                  ? 'Dosis ${imunisasi.urutanDosis}'
                  : '-',
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _primary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ImunisasiProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            backgroundColor: _cardWhite,
            elevation: 0,
            title: const Text('Daftar Imunisasi'),
            centerTitle: false,
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Daftar Imunisasi',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _textDark),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Kelola dan catat imunisasi anak.',
                      style: TextStyle(fontSize: 13, color: _textGrey),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  onChanged: _onSearch,
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau NIK anak...',
                    prefixIcon: const Icon(Icons.search, color: _textGrey),
                    filled: true,
                    fillColor: _inputBg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _primary, width: 1.5)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: provider.isLoading
                    ? const Center(child: CircularProgressIndicator(color: _primary))
                    : provider.errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.wifi_off_rounded, size: 48, color: _textGrey),
                            const SizedBox(height: 12),
                            Text(provider.errorMessage ?? 'Gagal memuat', style: TextStyle(color: _textGrey)),
                            const SizedBox(height: 16),
                            ElevatedButton(onPressed: provider.loadList, child: const Text('Coba Lagi')),
                          ],
                        ),
                      )
                    : _searchQuery != null && _searchQuery!.isNotEmpty && provider.list.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.search_off_rounded, size: 48, color: _textGrey),
                            const SizedBox(height: 12),
                            Text(
                              'Tidak ada imunisasi untuk "$_searchQuery"',
                              style: const TextStyle(fontSize: 13, color: _textGrey),
                            ),
                          ],
                        ),
                      )
                    : provider.list.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(color: const Color(0xFFF0EBFF), borderRadius: BorderRadius.circular(24)),
                              child: const Icon(Icons.vaccines_outlined, color: _primary, size: 40),
                            ),
                            const SizedBox(height: 16),
                            const Text('Belum ada data imunisasi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _textDark)),
                            const SizedBox(height: 8),
                            const Text('Mulai mencatat imunisasi pertama.', style: TextStyle(fontSize: 13, color: _textGrey)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        color: _primary,
                        onRefresh: () => provider.loadList(
                          search: _searchQuery?.isEmpty == true ? null : _searchQuery,
                        ),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: provider.list.length,
                          itemBuilder: (context, index) =>
                              _buildImunisasiItem(provider.list[index]),
                        ),
                      ),
                    ),
                  ],
                ),
              );
      },
    );
  }
}
