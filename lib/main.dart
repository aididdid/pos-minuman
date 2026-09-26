import 'package:flutter/material.dart';

import 'screens/pesanan.dart';
import 'screens/laporan.dart';
import 'screens/tetapan.dart';

void main() => runApp(const PosMinumanApp());

class PosMinumanApp extends StatelessWidget {
  const PosMinumanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'POS Minuman',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF00695C),
        // Butang besar — untuk jari di kaunter, bukan tetikus.
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 52),
            textStyle: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      ),
      home: const SkrinUtama(),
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

  /// Kunci untuk memaksa skrin dibina semula bila tab ditekan.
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
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.point_of_sale), label: 'Pesanan'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Laporan'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Tetapan'),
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
