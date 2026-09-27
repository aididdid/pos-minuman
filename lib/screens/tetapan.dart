import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/printer.dart';
import '../data/teks.dart';
import 'tetapan_kedai.dart';
import 'tetapan_menu.dart';
import 'tetapan_printer.dart';

/// Tetapan — empat pilihan sahaja.
///
/// Setiap satu membuka halaman sendiri, supaya skrin ini
/// sentiasa pendek dan mudah dibaca di kaunter.
class SkrinTetapan extends StatefulWidget {
  const SkrinTetapan({super.key});

  @override
  State<SkrinTetapan> createState() => SkrinTetapanState();
}

class SkrinTetapanState extends State<SkrinTetapan> {
  String _namaKedai = 'KEDAI MINUMAN';
  int _bilMenu = 0;
  String _statusPrinter = '—';
  bool _printerSedia = false;

  @override
  void initState() {
    super.initState();
    muatSemula();
  }

  /// Dipanggil dari SkrinUtama bila tab Tetapan ditekan.
  void muatSemula() => _muat();

  Future<void> _muat() async {
    final t = await Db.tetapan();
    final m = await Db.senaraiMenu();
    final jenis = (t['jenis_printer'] as String?) ?? 'bluetooth';
    final ip = (t['ip_printer'] as String?) ?? '';
    final port = (t['port_printer'] as int?) ?? 9100;

    if (jenis == 'wifi') {
      final ok = ip.trim().isNotEmpty &&
          await Printer.sediaIkutJenis(jenis: 'wifi', ip: ip, port: port);
      if (!mounted) return;
      setState(() {
        _namaKedai = (t['nama_kedai'] as String?) ?? 'KEDAI MINUMAN';
        _bilMenu = m.length;
        _printerSedia = ok;
        _statusPrinter = ok
            ? 'WiFi $ip'
            : (ip.trim().isEmpty ? T.belumSambung : 'WiFi tidak menjawab');
      });
      return;
    }

    final kebenaran = await Printer.adaKebenaran();
    final hidup = kebenaran ? await Printer.bluetoothHidup() : false;
    final tersambung = hidup ? await Printer.sedia() : false;

    if (!mounted) return;
    setState(() {
      _namaKedai = (t['nama_kedai'] as String?) ?? 'KEDAI MINUMAN';
      _bilMenu = m.length;
      _printerSedia = tersambung;
      if (tersambung) {
        _statusPrinter = T.tersambung;
      } else if (!kebenaran) {
        _statusPrinter = T.perluKebenaran;
      } else if (!hidup) {
        _statusPrinter = T.bluetoothMati;
      } else {
        _statusPrinter = T.belumSambung;
      }
    });
  }

  Future<void> _tukarBahasa() async {
    final t = await Db.tetapan();
    final kini = (t['bahasa'] as String?) ?? 'ms';

    if (!mounted) return;
    final pilih = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(T.tukarBahasa),
        children: [
          RadioListTile<String>(
            value: 'ms',
            groupValue: kini,
            title: Text(T.bahasaMelayu),
            onChanged: (v) => Navigator.pop(ctx, v),
          ),
          RadioListTile<String>(
            value: 'en',
            groupValue: kini,
            title: Text(T.bahasaInggeris),
            onChanged: (v) => Navigator.pop(ctx, v),
          ),
        ],
      ),
    );

    if (pilih == null || pilih == kini) return;

    await Db.simpanBahasa(pilih);
    T.tetapkan(pilih == 'en' ? Bahasa.en : Bahasa.ms);
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(T.tetapan),
        actions: [
          IconButton(
            tooltip: T.refresh,
            icon: const Icon(Icons.refresh),
            onPressed: _muat,
          ),
        ],
      ),
      body: ListView(
        children: [
          const SizedBox(height: 8),
          _tile(
            ikon: Icons.storefront_outlined,
            tajuk: T.namaKedai,
            nilai: _namaKedai,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SkrinTetapanKedai()),
              );
              await _muat();
            },
          ),
          _tile(
            ikon: _printerSedia ? Icons.print : Icons.print_disabled,
            tajuk: T.printer,
            nilai: _statusPrinter,
            warna: _printerSedia ? Colors.green.shade700 : null,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SkrinTetapanPrinter()),
              );
              await _muat();
            },
          ),
          _tile(
            ikon: Icons.local_cafe_outlined,
            tajuk: T.menu,
            nilai: '$_bilMenu ${T.item}',
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SkrinTetapanMenu()),
              );
              await _muat();
            },
          ),
          _tile(
            ikon: Icons.language,
            tajuk: T.labelBahasa,
            nilai: T.en ? 'English' : 'Bahasa Melayu',
            onTap: _tukarBahasa,
          ),
          const Divider(height: 32),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('POS Minuman  v1.0.0',
                    style:
                        TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                const SizedBox(height: 2),
                Text(T.dataDalamPeranti,
                    style:
                        TextStyle(fontSize: 11, color: Colors.grey.shade500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile({
    required IconData ikon,
    required String tajuk,
    required String nilai,
    required VoidCallback onTap,
    Color? warna,
  }) {
    final warnaIkon = warna ?? Theme.of(context).colorScheme.primary;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: warnaIkon.withValues(alpha: 0.12),
        child: Icon(ikon, size: 20, color: warnaIkon),
      ),
      title: Text(tajuk,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      subtitle: Text(nilai,
          style:
              TextStyle(fontSize: 13, color: warna ?? Colors.grey.shade600)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
