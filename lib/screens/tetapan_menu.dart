import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../data/teks.dart';

/// Halaman Menu — senarai minuman, tambah/edit/buang.
class SkrinTetapanMenu extends StatefulWidget {
  const SkrinTetapanMenu({super.key});

  @override
  State<SkrinTetapanMenu> createState() => _SkrinTetapanMenuState();
}

class _SkrinTetapanMenuState extends State<SkrinTetapanMenu> {
  final _fmt = NumberFormat('#,##0.00');
  final _carianCtl = TextEditingController();

  List<Map<String, Object?>> _menu = [];
  List<Map<String, Object?>> _ditapis = [];

  @override
  void initState() {
    super.initState();
    _muat();
    _carianCtl.addListener(_tapisan);
  }

  @override
  void dispose() {
    _carianCtl.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    final m = await Db.senaraiMenu();
    if (!mounted) return;
    setState(() {
      _menu = m;
      _tapisan();
    });
  }

  void _tapisan() {
    final q = _carianCtl.text.trim().toLowerCase();
    setState(() {
      _ditapis = q.isEmpty
          ? _menu
          : _menu
              .where((m) => (m['nama'] as String).toLowerCase().contains(q))
              .toList();
    });
  }

  Future<void> _borang({Map<String, Object?>? sedia}) async {
    final namaCtl = TextEditingController(text: sedia?['nama'] as String? ?? '');
    final hargaCtl = TextEditingController(
        text: sedia == null ? '' : (sedia['harga'] as num).toStringAsFixed(2));

    final selesai = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(sedia == null ? T.tambahMenu : T.editMenu),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: namaCtl,
              decoration: InputDecoration(
                  labelText: T.namaMinuman, border: const OutlineInputBorder()),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: hargaCtl,
              decoration: InputDecoration(
                  labelText: T.harga,
                  prefixText: 'RM ',
                  border: const OutlineInputBorder()),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(T.contohHarga,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(T.batal)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(T.selesai)),
        ],
      ),
    );

    if (selesai != true) return;

    final nama = namaCtl.text.trim();
    final bersih = hargaCtl.text.trim().replaceAll(RegExp(r'[^0-9.]'), '');
    final harga = double.tryParse(bersih);

    if (nama.isEmpty) {
      _pesan(T.namaMestiDiisi);
      return;
    }
    if (harga == null || harga <= 0) {
      _pesan(T.hargaTidakSah);
      return;
    }
    if (harga > 1000) {
      _pesan(T.hargaMelebihi);
      return;
    }

    if (sedia == null) {
      await Db.tambahMenu(nama, harga);
    } else {
      await Db.kemasMenu(sedia['id'] as int, nama, harga);
    }
    await _muat();
    _pesan(T.disimpan);
  }

  Future<void> _buang(Map<String, Object?> item) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(T.buangMenu),
        content: Text('"${item['nama']}" ${T.buangMenuNota}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(T.batal)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(T.buang)),
        ],
      ),
    );
    if (ya != true) return;
    await Db.buangMenu(item['id'] as int);
    await _muat();
  }

  void _pesan(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${T.menu}  (${_menu.length})'),
        actions: [
          TextButton.icon(
            onPressed: () => _borang(),
            icon: const Icon(Icons.add, size: 18),
            label: Text(T.tambah),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _carianCtl,
              decoration: InputDecoration(
                hintText: T.cariMenu,
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _carianCtl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () => _carianCtl.clear(),
                      ),
                isDense: true,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          Expanded(
            child: _ditapis.isEmpty
                ? Center(
                    child: Text(
                      _menu.isEmpty ? T.tiadaMenuTambahTekan : T.tiadaMenuSepadan,
                      style: const TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.separated(
                    itemCount: _ditapis.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final it = _ditapis[i];
                      return ListTile(
                        title: Text(it['nama'] as String,
                            style: const TextStyle(fontSize: 15)),
                        subtitle: Text(
                            'RM ${_fmt.format((it['harga'] as num).toDouble())}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: T.ubah,
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _borang(sedia: it),
                            ),
                            IconButton(
                              tooltip: T.buang,
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () => _buang(it),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
