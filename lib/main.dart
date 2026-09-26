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
class SkrinUtama extends StatefulWidget {
  const SkrinUtama({super.key});

  @override
  State<SkrinUtama> createState() => _SkrinUtamaState();
}

class _SkrinUtamaState extends State<SkrinUtama> {
  int _tab = 0;

  // IndexedStack: skrin kekal hidup apabila tukar tab,
  // jadi cart tidak hilang bila buka Laporan.
  static const _skrin = [SkrinPesanan(), SkrinLaporan(), SkrinTetapan()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tab, children: _skrin),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.point_of_sale), label: 'Pesanan'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart), label: 'Laporan'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Tetapan'),
        ],
      ),
    );
  }
}
