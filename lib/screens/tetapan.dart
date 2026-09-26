import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';

/// Tetapan — urus menu, printer, dan maklumat kedai.
class SkrinTetapan extends StatefulWidget {
  const SkrinTetapan({super.key});

  @override
  State<SkrinTetapan> createState() => _SkrinTetapanState();
}

class _SkrinTetapanState extends State<SkrinTetapan> {
  final _fmt = NumberFormat('#,##0.00');
  List<Map<String, Object?>> _menu = [];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final m = await Db.senaraiMenu();
    if (!mounted) return;
    setState(() => _menu = m);
  }

  Future<void> _borangMenu({Map<String, Object?>? sedia}) async {
    final namaCtl = TextEditingController(text: sedia?['nama'] as String? ?? '');
    final hargaCtl = TextEditingController(
        text: sedia == null
            ? ''
            : (sedia['harga'] as num).toStringAsFixed(2));

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(sedia == null ? 'Tambah Menu' : 'Edit Menu'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: namaCtl,
              decoration: const InputDecoration(
                  labelText: 'Nama minuman', border: OutlineInputBorder()),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: hargaCtl,
              decoration: const InputDecoration(
                  labelText: 'Harga (RM)',
                  prefixText: 'RM ',
                  border: OutlineInputBorder()),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan')),
        ],
      ),
    );

    if (simpan != true) return;

    final nama = namaCtl.text.trim();
    final harga = double.tryParse(hargaCtl.text.trim());

    if (nama.isEmpty || harga == null || harga <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nama dan harga mesti diisi')));
      return;
    }

    if (sedia == null) {
      await Db.tambahMenu(nama, harga);
    } else {
      await Db.kemasMenu(sedia['id'] as int, nama, harga);
    }
    await _muat();
  }

  Future<void> _buang(Map<String, Object?> item) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buang menu?'),
        content: Text(
            '"${item['nama']}" tidak lagi muncul di skrin pesanan.\n\n'
            'Jualan lama kekal dalam laporan.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Buang')),
        ],
      ),
    );
    if (ya != true) return;
    await Db.buangMenu(item['id'] as int);
    await _muat();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tetapan')),
      body: ListView(
        children: [
          const _TajukSeksyen('Menu Minuman'),
          ..._menu.map((it) => ListTile(
                title: Text(it['nama'] as String),
                subtitle: Text('RM ${_fmt.format((it['harga'] as num).toDouble())}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _borangMenu(sedia: it),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _buang(it),
                    ),
                  ],
                ),
              )),
          Padding(
            padding: const EdgeInsets.all(12),
            child: OutlinedButton.icon(
              onPressed: () => _borangMenu(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Menu'),
            ),
          ),
          const Divider(),
          const _TajukSeksyen('Printer'),
          const ListTile(
            leading: Icon(Icons.print_outlined),
            title: Text('Sambung Printer'),
            subtitle: Text(
                'Pair printer dalam Settings Bluetooth Android dahulu, '
                'kemudian pilih di sini.'),
            trailing: Icon(Icons.chevron_right),
          ),
          const Divider(),
          const _TajukSeksyen('Maklumat'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('POS Minuman'),
            subtitle: Text('v1.0.0 — data disimpan dalam tablet sahaja'),
          ),
        ],
      ),
    );
  }
}

class _TajukSeksyen extends StatelessWidget {
  const _TajukSeksyen(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(teks,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
            letterSpacing: 0.5,
          )),
    );
  }
}
