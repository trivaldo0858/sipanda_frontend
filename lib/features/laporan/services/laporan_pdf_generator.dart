import 'dart:typed_data';

import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class LaporanPemeriksaanPdfItem {
  const LaporanPemeriksaanPdfItem({
    required this.tanggal,
    required this.namaBalita,
    required this.beratBadan,
    required this.tinggiBadan,
    required this.status,
  });

  final DateTime tanggal;
  final String namaBalita;
  final String beratBadan;
  final String tinggiBadan;
  final String status;
}

Future<Uint8List> generateLaporanPdf({
  required String namaPosyandu,
  required DateTime periodeAwal,
  required DateTime periodeAkhir,
  required int totalBalita,
  required int jumlahKunjungan,
  required int balitaDiperiksa,
  required int jumlahImunisasi,
  required List<LaporanPemeriksaanPdfItem> pemeriksaan,
  DateTime? tanggalCetak,
}) async {
  await initializeDateFormatting('id_ID');
  final dateFormat = DateFormat('dd MMMM yyyy', 'id_ID');
  final printedAt = dateFormat.format(tanggalCetak ?? DateTime.now());
  final pdf = pw.Document();

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 40),
      header: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            'LAPORAN KEGIATAN POSYANDU',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            namaPosyandu,
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            'Periode: ${dateFormat.format(periodeAwal)} - ${dateFormat.format(periodeAkhir)}',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.SizedBox(height: 10),
          pw.Divider(color: PdfColors.blue700, thickness: 1.5),
        ],
      ),
      footer: (context) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Halaman ${context.pageNumber}',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
        ),
      ),
      build: (context) => [
        pw.SizedBox(height: 8),
        pw.Text(
          'Ringkasan Statistik',
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          columnWidths: const {
            0: pw.FlexColumnWidth(1),
            1: pw.FlexColumnWidth(1),
          },
          children: [
            pw.TableRow(
              children: [
                _statCell('Total Balita Terdaftar', totalBalita),
                _statCell('Jumlah Kunjungan', jumlahKunjungan),
              ],
            ),
            pw.TableRow(
              children: [
                _statCell('Balita Diperiksa', balitaDiperiksa),
                _statCell('Jumlah Imunisasi', jumlahImunisasi),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 18),
        pw.Text(
          'Rincian Pemeriksaan / Penimbangan Balita',
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          columnWidths: const {
            0: pw.FlexColumnWidth(0.45),
            1: pw.FlexColumnWidth(1.05),
            2: pw.FlexColumnWidth(1.8),
            3: pw.FlexColumnWidth(0.9),
            4: pw.FlexColumnWidth(0.9),
            5: pw.FlexColumnWidth(1.25),
          },
          children: [
            pw.TableRow(
              repeat: true,
              decoration: const pw.BoxDecoration(color: PdfColors.blue50),
              children: [
                'No',
                'Tanggal',
                'Nama Balita',
                'Berat (kg)',
                'Tinggi (cm)',
                'Keterangan/Status',
              ].map(_tableHeaderCell).toList(),
            ),
            if (pemeriksaan.isEmpty)
              pw.TableRow(
                children: [
                  _tableCell('-'),
                  _tableCell('-'),
                  _tableCell('Tidak ada data pemeriksaan pada periode ini.'),
                  _tableCell('-'),
                  _tableCell('-'),
                  _tableCell('-'),
                ],
              )
            else
              ...pemeriksaan.indexed.map(
                (record) => pw.TableRow(
                  children: [
                    _tableCell('${record.$1 + 1}'),
                    _tableCell(dateFormat.format(record.$2.tanggal)),
                    _tableCell(record.$2.namaBalita),
                    _tableCell(record.$2.beratBadan),
                    _tableCell(record.$2.tinggiBadan),
                    _tableCell(record.$2.status),
                  ],
                ),
              ),
          ],
        ),
        pw.SizedBox(height: 28),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text('Tanggal cetak: $printedAt'),
              pw.SizedBox(height: 48),
              pw.Text('Kader / Bidan Penanggung Jawab'),
              pw.SizedBox(height: 3),
              pw.SizedBox(width: 190, child: pw.Divider()),
            ],
          ),
        ),
      ],
    ),
  );

  return pdf.save();
}

pw.Widget _statCell(String label, int value) => pw.Container(
  padding: const pw.EdgeInsets.all(10),
  child: pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        label,
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
      ),
      pw.SizedBox(height: 5),
      pw.Text(
        '$value',
        style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
      ),
    ],
  ),
);

pw.Widget _tableHeaderCell(String value) => pw.Container(
  padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
  child: pw.Text(
    value,
    style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
  ),
);

pw.Widget _tableCell(String value) => pw.Container(
  padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
  child: pw.Text(value, style: const pw.TextStyle(fontSize: 7)),
);
