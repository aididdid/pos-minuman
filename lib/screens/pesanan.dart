import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../data/printer.dart';

/// Skrin pesanan — skrin utama. Satu ketukan = satu gelas.
class SkrinPesanan extends StatefulWidget {
  const SkrinPesanan({super.key});

  @override
  State<SkrinPesanan> createState() => _SkrinPesananState();
}

class _SkrinPesananState extends State<SkrinPesanan> {
  final _fmt = NumberFormat('#,##0.00');

  List<Map<String, Object?>> _menu = [];
  // nama -> {harga, qty}
  final Map<String, Map<String, dynamic>> _cart = {};

  double _jualanHari = 0;
  int _bilHari = 0;
  bool _sibuk = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final menu = await Db.senaraiMenu();
    final hari = await Db.jumlahHariIni();
    if (!mounted) return;
    setState(() {
      _menu = menu;
      _jualanHari = hari['jumlah'] ?? 0;
      _bilHari = (hari['bil'] ?? 0).toInt();
    });
  }

  double get _jumlahCart => _cart.values
      .fold(0.0, (s, it) => s + (it['harga'] as double) * (it['qty'] as int));

  int get _bilCart => _cart.values.fold(0, (s, it) => s + (it['qty'] as int));

  void _tambah(Map<String, Object?> item) {
    final nama = item['nama'] as String;
    setState(() {
      if (_cart.containsKey(nama)) {
        _cart[nama]!['qty'] = (_cart[nama]!['qty'] as int) + 1;
      } else {
        _cart[nama] = {'harga': item['harga'] as double, 'qty': 1};
      }
    });
  }

  void _kurang(String nama) {
    setState(() {
      final q = (_cart[nama]!['qty'] as int) - 1;
      if (q <= 0) {
        _cart.remove(nama);
      } else {
        _cart[nama]!['qty'] = q;
      }
    });
  }

  void _batal() {
    if (_cart.isEmpty) return;
    setState(() => _cart.clear());
    _pesan('Pesanan dibatalkan');
  }

  List<Map<String, dynamic>> get _itemsCart => _cart.entries
      .map((e) => {
            'nama': e.key,
            'harga': e.value['harga'] as double,
            'qty': e.value['qty'] as int,
          })
      .toList();

  Future<void> _cetakResit() async {
    if (_cart.isEmpty) {
      _pesan('Tiada item dalam pesanan');
      return;
    }

    setState(() => _sibuk = true);
    try {
      final sedia = await Printer.sedia();
      if (!sedia) {
        _pesan('Printer tidak disambung. Semak Settings > Bluetooth.');
        return;
      }

      final noResit = await Db.noResitSeterusnya();
      final items = _itemsCart;

      await Printer.cetakResit(
        namaKedai: 'KEDAI MINUMAN',
        barisAlamat: '',
        noResit: noResit,
        masa: DateTime.now(),
        items: items,
      );

      await Db.simpanJualan(noResit: noResit, items: items);

      if (!mounted) return;
      setState(() => _cart.clear());
      await _muat();
      _pesan('Resit #$noResit dicetak');
    } catch (e) {
      _pesan('Gagal cetak: $e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _cetakSemula() async {
    setState(() => _sibuk = true);
    try {
      final sedia = await Printer.sedia();
      if (!sedia) {
        _pesan('Printer tidak disambung.');
        return;
      }

      final resit = await Db.resitTerakhir();
      if (resit == null) {
        _pesan('Tiada resit untuk dicetak semula');
        return;
      }

      final j = resit['jualan'] as Map<String, Object?>;
      final butiran = (resit['butiran'] as List)
          .map((b) => {
                'nama': (b as Map)['nama'],
                'harga': (b['harga'] as num).toDouble(),
                'qty': (b['qty'] as num).toInt(),
              })
          .toList();

      await Printer.cetakResit(
        namaKedai: 'KEDAI MINUMAN',
        barisAlamat: '',
        noResit: (j['no_resit'] as num).toInt(),
        masa: DateTime.parse(j['masa'] as String),
        items: butiran,
      );

      _pesan('Resit #${j['no_resit']} dicetak semula');
    } catch (e) {
      _pesan('Gagal cetak semula: $e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  void _pesan(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(m),
        duration: const Duration(seconds: 2),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan'),
        actions: [
          // jumlah jualan hari ini
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Hari ini: RM ${_fmt.format(_jualanHari)}',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold)),
                Text('$_bilHari resit',
                    style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
      body: Row(
        children: [
          // ---- kiri: grid menu ----
          Expanded(
            flex: 3,
            child: _menu.isEmpty
                ? const Center(
                    child: Text('Tiada menu. Tambah dalam Tetapan > Menu.'))
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 220,
                      childAspectRatio: 1.4,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: _menu.length,
                    itemBuilder: (ctx, i) {
                      final it = _menu[i];
                      return _ButangMenu(
                        nama: it['nama'] as String,
                        harga: (it['harga'] as num).toDouble(),
                        fmt: _fmt,
                        onTap: () => _tambah(it),
                      );
                    },
                  ),
          ),

          // ---- kanan: cart ----
          Container(
            width: 340,
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  width: double.infinity,
                  child: Text('Pesanan Semasa',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                const Divider(height: 1),
                Expanded(
                  child: _cart.isEmpty
                      ? const Center(
                          child: Text('Tekan menu untuk mula',
                              style: TextStyle(color: Colors.grey)))
                      : ListView(
                          children: _cart.entries.map((e) {
                            final nama = e.key;
                            final qty = e.value['qty'] as int;
                            final harga = e.value['harga'] as double;
                            return ListTile(
                              dense: true,
                              title: Text(nama),
                              subtitle: Text(
                                  '${_fmt.format(harga)}  x$qty  =  ${_fmt.format(harga * qty)}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: () => _kurang(nama),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () => _tambah({
                                      'nama': nama,
                                      'harga': harga,
                                    }),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('JUMLAH  ($_bilCart item)',
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          Text('RM ${_fmt.format(_jumlahCart)}',
                              style: const TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: FilledButton.icon(
                          onPressed: _sibuk ? null : _cetakResit,
                          icon: _sibuk
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2))
                              : const Icon(Icons.print),
                          label: const Text('CETAK RESIT',
                              style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _sibuk ? null : _batal,
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _sibuk ? null : _cetakSemula,
                              child: const Text('Cetak Semula'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ButangMenu extends StatelessWidget {
  const _ButangMenu({
    required this.nama,
    required this.harga,
    required this.fmt,
    required this.onTap,
  });

  final String nama;
  final double harga;
  final NumberFormat fmt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                nama,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text('RM ${fmt.format(harga)}',
                  style: const TextStyle(fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}
