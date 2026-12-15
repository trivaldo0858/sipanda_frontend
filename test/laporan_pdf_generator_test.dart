import 'package:flutter_test/flutter_test.dart';
import 'package:sipanda_app/features/laporan/services/laporan_pdf_generator.dart';

void main() {
  test('generates a printable PDF with report data', () async {
    final bytes = await generateLaporanPdf(
      namaPosyandu: 'Posyandu Melon',
      periodeAwal: DateTime(2026, 12, 1),
      periodeAkhir: DateTime(2026, 12, 14),
      totalBalita: 24,
      jumlahKunjungan: 8,
      balitaDiperiksa: 7,
      jumlahImunisasi: 3,
      pemeriksaan: [
        LaporanPemeriksaanPdfItem(
          tanggal: DateTime(2026, 12, 10),
          namaBalita: 'Anak Contoh',
          beratBadan: '12,5',
          tinggiBadan: '85,0',
          status: 'Disetujui',
        ),
      ],
      tanggalCetak: DateTime(2026, 12, 14),
    );

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });
}
