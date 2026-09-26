import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../data/eksport.dart';
import '../data/teks.dart';
import '../data/laporan.dart';

/// Skrin laporan — harian, bulanan, tahunan.
/// Boleh muat turun PDF (untuk rekod) atau CSV (untuk akauntan).
class SkrinLaporan extends StatefulWidget {
  const SkrinLaporan({super.key});

  @override
  State<SkrinLaporan> createState() => SkrinLaporanState();
}

enum Julat { harian, bulanan, tahunan }

class SkrinLaporanState extends State<SkrinLaporan> {
  final _fmt = NumberFormat('#,##0.00');
  final _tarikhFmt = DateFormat('dd/MM/yyyy');

  Julat _julat = Julat.harian;
  DateTime _tarikh = DateTime.now();

  Map<String, double> _ringkasan = {'bil': 0, 'jumlah': 0};
  List<Map<String, Object?>> _item = [];
  List<Map<String, Object?>> _harian = [];
  bool _sibuk = false;
  String namaKedai = 'KEDAI MINUMAN';

  @override
  void initState() {
    super.initState();
    _muatNama();
    _muat();
  }

  Future<void> _muatNama() async {
    final t = await Db.tetapan();
    if (!mounted) return;
    setState(() =>
        namaKedai = (t['nama_kedai'] as String?) ?? 'KEDAI MINUMAN');
  }

  /// Dipanggil dari SkrinUtama bila tab Laporan ditekan —
  /// supaya jualan terbaru terus kelihatan.
  void muatSemula() {
    _muatNama();
    _muat();
  }

  /// Julat tarikh (dari, sampai) dalam format ISO YYYY-MM-DD.
  (String, String) get _dariSampai {
    switch (_julat) {
      case Julat.harian:
        final d = DateTime(_tarikh.year, _tarikh.month, _tarikh.day);
        final s = d.toIso8601String().substring(0, 10);
        return (s, s);
      case Julat.bulanan:
        final mula = DateTime(_tarikh.year, _tarikh.month, 1);
        final akhir = DateTime(_tarikh.year, _tarikh.month + 1, 0);
        return (
          mula.toIso8601String().substring(0, 10),
          akhir.toIso8601String().substring(0, 10),
        );
      case Julat.tahunan:
        return (
          DateTime(_tarikh.year, 1, 1).toIso8601String().substring(0, 10),
          DateTime(_tarikh.year, 12, 31).toIso8601String().substring(0, 10),
        );
    }
  }

  Future<void> _muat() async {
    final (dari, sampai) = _dariSampai;
    final r = await Db.ringkasan(dari, sampai);
    final it = await Db.itemLaku(dari, sampai);
    final h = _julat == Julat.harian
        ? <Map<String, Object?>>[]
        : await Db.jualanHarian(dari, sampai);
    if (!mounted) return;
    setState(() {
      _ringkasan = r;
      _item = it;
      _harian = h;
    });
  }

  String get _tajuk {
    switch (_julat) {
      case Julat.harian:
        return '${T.laporanHarian} — ${_tarikhFmt.format(_tarikh)}';
      case Julat.bulanan:
        return '${T.laporanBulanan} — ${DateFormat('MMMM yyyy').format(_tarikh)}';
      case Julat.tahunan:
        return '${T.laporanTahunan} — ${_tarikh.year}';
    }
  }

  String get _namaFail {
    final (dari, sampai) = _dariSampai;
    return switch (_julat) {
      Julat.harian => 'laporan_$dari.pdf',
      Julat.bulanan => 'laporan_bulanan_$dari.pdf',
      Julat.tahunan => 'laporan_tahunan_${_tarikh.year}.pdf',
    };
  }

  Future<void> _pdf() async {
    setState(() => _sibuk = true);
    try {
      final (dari, sampai) = _dariSampai;
      final bytes = await Laporan.bina(
        namaKedai: namaKedai,
        tajuk: _tajuk,
        dari: dari,
        sampai: sampai,
        ringkasan: _ringkasan,
        itemLaku: _item,
        harian: _harian,
      );
      await Eksport.kongsiPdf(bytes, _namaFail);
    } catch (e) {
      _pesan('${T.gagalJanaPdf}: \$e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _csv() async {
    setState(() => _sibuk = true);
    try {
      final (dari, sampai) = _dariSampai;
      final fail = await Eksport.csv(dari, sampai);
      await Eksport.kongsi(fail, 'Jualan $dari hingga $sampai');
    } catch (e) {
      _pesan('${T.gagalEksportCsv}: \$e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  void _pesan(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _pilihTarikh() async {
    final pilih = await showDatePicker(
      context: context,
      initialDate: _tarikh,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (pilih == null) return;
    setState(() => _tarikh = pilih);
    await _muat();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(T.laporan)),
      body: Column(
        children: [
          // ---- pemilih julat ----
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                SegmentedButton<Julat>(
                  segments: const [
                    ButtonSegment(value: Julat.harian, label: Text(T.harian)),
                    ButtonSegment(value: Julat.bulanan, label: Text(T.bulanan)),
                    ButtonSegment(value: Julat.tahunan, label: Text(T.tahunan)),
                  ],
                  selected: {_julat},
                  onSelectionChanged: (s) async {
                    setState(() => _julat = s.first);
                    await _muat();
                  },
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: _pilihTarikh,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(_julat == Julat.tahunan
                      ? '${_tarikh.year}'
                      : _tarikhFmt.format(_tarikh)),
                ),
              ],
            ),
          ),

          // ---- ringkasan ----
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _angka(T.jumlahResit, _ringkasan['bil']!.toStringAsFixed(0)),
                    _angka(T.jumlahJualan, 'RM ${_fmt.format(_ringkasan['jumlah'])}'),
                    _angka(
                      T.purata,
                      _ringkasan['bil']! > 0
                          ? 'RM ${_fmt.format(_ringkasan['jumlah']! / _ringkasan['bil']!)}'
                          : 'RM 0.00',
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ---- butang eksport ----
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _sibuk ? null : _pdf,
                    icon: const Icon(Icons.picture_as_pdf),
                    label: Text(T.muatTurunPdf),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _sibuk ? null : _csv,
                    icon: const Icon(Icons.table_chart_outlined),
                    label: Text(T.eksportCsv),
                  ),
                ),
              ],
            ),
          ),

          // ---- senarai item ----
          Expanded(
            child: _item.isEmpty
                ? Center(child: Text(T.tiadaJualanTempoh))
                : ListView.separated(
                    itemCount: _item.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final r = _item[i];
                      return ListTile(
                        title: Text(r['nama'].toString()),
                        subtitle: Text('${r['qty']} ${T.gelas}'),
                        trailing: Text(
                          'RM ${_fmt.format((r['jumlah'] as num).toDouble())}',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _angka(String label, String nilai) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(nilai,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
