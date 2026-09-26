import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import 'resit.dart';

/// Sejarah pesanan — untuk kes pelanggan datang semula minta resit.
///
/// Boleh cari ikut nombor resit atau tarikh, kemudian buka semula
/// resit itu untuk dilihat atau dicetak.
class SkrinSejarah extends StatefulWidget {
  const SkrinSejarah({super.key});

  @override
  State<SkrinSejarah> createState() => _SkrinSejarahState();
}

class _SkrinSejarahState extends State<SkrinSejarah> {
  final _fmt = NumberFormat('#,##0.00');
  final _carianCtl = TextEditingController();

  List<Map<String, Object?>> _senarai = [];
  bool _sibuk = true;

  @override
  void initState() {
    super.initState();
    _muat();
    _carianCtl.addListener(_muat);
  }

  @override
  void dispose() {
    _carianCtl.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    final s = await Db.senaraiJualan(carian: _carianCtl.text);
    if (!mounted) return;
    setState(() {
      _senarai = s;
      _sibuk = false;
    });
  }

  /// Buka resit lama — pelanggan boleh lihat atau cetak.
  Future<void> _buka(Map<String, Object?> jualan) async {
    final butiran = await Db.butiranJualan(jualan['id'] as int);
    final items = butiran
        .map((b) => {
              'nama': b['nama'],
              'harga': (b['harga'] as num).toDouble(),
              'qty': (b['qty'] as num).toInt(),
            })
        .toList();

    final t = await Db.tetapan();
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SkrinResit(
          namaKedai: (t['nama_kedai'] as String?) ?? 'KEDAI MINUMAN',
          barisAlamat: (t['baris_alamat'] as String?) ?? '',
          noResit: (jualan['no_resit'] as num).toInt(),
          masa: DateTime.parse(jualan['masa'] as String),
          items: items,
          jualanId: jualan['id'] as int,
          bolehCetak: true,
        ),
      ),
    );
    await _muat();
  }

  String _tarikhPendek(String iso) {
    try {
      final d = DateTime.parse(iso);
      final hari = DateFormat('dd/MM/yy').format(d);
      final jam = DateFormat('HH:mm').format(d);
      return '$hari  $jam';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sejarah Pesanan'),
        actions: [
          IconButton(
            tooltip: 'Muat semula',
            icon: const Icon(Icons.refresh),
            onPressed: _muat,
          ),
        ],
      ),
      body: Column(
        children: [
          // ---- carian ----
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: TextField(
              controller: _carianCtl,
              decoration: InputDecoration(
                hintText: 'Cari no. resit atau tarikh (2026-09-27)',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _carianCtl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () => _carianCtl.clear(),
                      ),
                isDense: true,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),

          // ---- senarai ----
          Expanded(
            child: _sibuk
                ? const Center(child: CircularProgressIndicator())
                : _senarai.isEmpty
                    ? Center(
                        child: Text(
                          _carianCtl.text.isEmpty
                              ? 'Tiada pesanan lagi'
                              : 'Tiada pesanan sepadan',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _senarai.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final j = _senarai[i];
                          final dicetak = (j['dicetak'] as int?) == 1;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: dicetak
                                  ? Colors.green.shade100
                                  : Colors.amber.shade100,
                              child: Text(
                                '#${j['no_resit']}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: dicetak
                                      ? Colors.green.shade800
                                      : Colors.orange.shade900,
                                ),
                              ),
                            ),
                            title: Text('RM ${_fmt.format((j['jumlah'] as num).toDouble())}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            subtitle: Row(
                              children: [
                                Text(_tarikhPendek(j['masa'] as String)),
                                if (!dicetak) ...[
                                  const SizedBox(width: 8),
                                  Icon(Icons.print_disabled,
                                      size: 12, color: Colors.orange.shade700),
                                  const SizedBox(width: 2),
                                  Text('belum cetak',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.orange.shade700)),
                                ],
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _buka(j),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
