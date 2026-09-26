import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'teks.dart';

/// Jana laporan PDF — harian, bulanan, tahunan.
/// Pelanggan boleh muat turun dan simpan untuk rekod sendiri.
class Laporan {
  static final _fmt = NumberFormat('#,##0.00');
  static final _tarikhFmt = DateFormat('dd/MM/yyyy');

  /// Bina PDF laporan.
  ///
  /// [tajuk]      — contoh: "Laporan Bulanan — September 2026"
  /// [dari]/[sampai] — tarikh ISO (YYYY-MM-DD)
  /// [ringkasan]  — {bil, jumlah}
  /// [itemLaku]   — senarai {nama, qty, jumlah}
  /// [harian]     — senarai {tarikh, bil, jumlah} (boleh kosong)
  static Future<List<int>> bina({
    required String namaKedai,
    required String tajuk,
    required String dari,
    required String sampai,
    required Map<String, double> ringkasan,
    required List<Map<String, Object?>> itemLaku,
    required List<Map<String, Object?>> harian,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (ctx) => [
          // ---- kepala ----
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(namaKedai,
                    style: pw.TextStyle(
                        fontSize: 18, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 2),
                pw.Text(tajuk, style: const pw.TextStyle(fontSize: 13)),
                pw.SizedBox(height: 2),
                pw.Text('${_fmtTarikh(dari)}  ${T.hingga}  ${_fmtTarikh(sampai)}',
                    style: const pw.TextStyle(
                        fontSize: 10, color: PdfColors.grey700)),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // ---- ringkasan ----
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _kotak(T.jumlahResit, ringkasan['bil']!.toStringAsFixed(0)),
                _kotak(T.jumlahJualan, 'RM ${_fmt.format(ringkasan['jumlah'])}'),
                _kotak(
                    T.purata,
                    ringkasan['bil']! > 0
                        ? 'RM ${_fmt.format(ringkasan['jumlah']! / ringkasan['bil']!)}'
                        : 'RM 0.00'),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // ---- item paling laku ----
          if (itemLaku.isNotEmpty) ...[
            pw.Text(T.jualanIkutItem,
                style:
                    pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: ['${T.item}', 'Qty', '${T.jumlah} (RM)'],
              data: itemLaku
                  .map((r) => [
                        r['nama'].toString(),
                        r['qty'].toString(),
                        _fmt.format((r['jumlah'] as num).toDouble()),
                      ])
                  .toList(),
              headerStyle:
                  pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 10),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColors.grey300),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
                2: pw.Alignment.centerRight,
              },
            ),
            pw.SizedBox(height: 20),
          ],

          // ---- pecahan harian (bulanan/tahunan) ----
          if (harian.isNotEmpty) ...[
            pw.Text(T.pecahanHarian,
                style:
                    pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: [T.tarikh, T.jumlahResit, '${T.jumlahJualan} (RM)'],
              data: harian
                  .map((r) => [
                        _fmtTarikh(r['tarikh'].toString()),
                        r['bil'].toString(),
                        _fmt.format((r['jumlah'] as num).toDouble()),
                      ])
                  .toList(),
              headerStyle:
                  pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 10),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColors.grey300),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
                2: pw.Alignment.centerRight,
              },
            ),
          ],

          pw.SizedBox(height: 24),
          pw.Divider(),
          pw.Text(
            '${T.dijanaPada} ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _kotak(String label, String nilai) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        pw.SizedBox(height: 3),
        pw.Text(nilai,
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
      ],
    );
  }

  static String _fmtTarikh(String iso) {
    try {
      return _tarikhFmt.format(DateTime.parse(iso));
    } catch (_) {
      return iso;
    }
  }
}
