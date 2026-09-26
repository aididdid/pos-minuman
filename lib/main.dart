import 'package:flutter/material.dart';

import 'data/db.dart';
import 'data/teks.dart';
import 'screens/pesanan.dart';
import 'screens/laporan.dart';
import 'screens/tetapan.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Baca bahasa yang disimpan sebelum skrin pertama dibina,
  // supaya UI tidak berkelip antara dua bahasa semasa mula.
  try {
    final t = await Db.tetapan();
    final kod = (t['bahasa'] as String?) ?? 'ms';
    T.tetapkan(kod == 'en' ? Bahasa.en : Bahasa.ms);
  } catch (_) {
    T.tetapkan(Bahasa.ms);
  }
  runApp(const PosMinumanApp());
}

class PosMinumanApp extends StatelessWidget {
  const PosMinumanApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Dengar perubahan bahasa — seluruh aplikasi dibina semula
    // apabila pengguna menukar bahasa.
    return ValueListenableBuilder<Bahasa>(
      valueListenable: T.pemberitahu,
      builder: (ctx, bahasa, _) => MaterialApp(
        title: 'POS Minuman',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF00695C),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 52),
              textStyle:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        home: const SkrinUtama(),
      ),
    );
  }
}

/// Rangka utama dengan navigasi bawah.
///
/// Skrin dimuat semula setiap kali tab ditekan — kalau tidak,
/// skrin Laporan akan tunjuk data lama selepas jualan baharu
/// (IndexedStack mengekalkan skrin hidup, jadi initState hanya
/// berjalan sekali).
class SkrinUtama extends StatefulWidget {
  const SkrinUtama({super.key});

  @override
  State<SkrinUtama> createState() => _SkrinUtamaState();
}

class _SkrinUtamaState extends State<SkrinUtama> {
  int _tab = 0;

  final _kunciPesanan = GlobalKey<SkrinPesananState>();
  final _kunciLaporan = GlobalKey<SkrinLaporanState>();
  final _kunciTetapan = GlobalKey<SkrinTetapanState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          SkrinPesanan(key: _kunciPesanan),
          SkrinLaporan(key: _kunciLaporan),
          SkrinTetapan(key: _kunciTetapan),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _pilihTab,
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.point_of_sale), label: T.pesanan),
          NavigationDestination(
              icon: const Icon(Icons.bar_chart), label: T.laporan),
          NavigationDestination(
              icon: const Icon(Icons.settings), label: T.tetapan),
        ],
      ),
    );
  }

  void _pilihTab(int i) {
    setState(() => _tab = i);

    // Muat semula data skrin yang dipilih — supaya ia sentiasa terkini.
    // Skrin lain kekal hidup (cart tidak hilang bila tukar tab).
    switch (i) {
      case 0:
        _kunciPesanan.currentState?.muatSemula();
        break;
      case 1:
        _kunciLaporan.currentState?.muatSemula();
        break;
      case 2:
        _kunciTetapan.currentState?.muatSemula();
        break;
    }
  }
}
