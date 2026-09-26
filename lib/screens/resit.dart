import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../data/printer.dart';

/// Paparan resit di skrin — untuk pelanggan ambil gambar
/// apabila resit fizikal tidak keluar (printer rosak / tiada kertas).
///
/// Reka bentuk meniru resit kertas supaya ia kelihatan biasa
/// dan mudah difahami pelanggan.
class SkrinResit extends StatefulWidget {
  const SkrinResit({
    super.key,
    required this.namaKedai,
    this.barisAlamat = '',
    required this.noResit,
    required this.masa,
    required this.items,
    this.jualanId,
    this.bolehCetak = true,
  });

  final String namaKedai;
  final String barisAlamat;
  final int noResit;
  final DateTime masa;
  final List<Map<String, dynamic>> items;

  /// Kalau diberi, cetak dari skrin ini akan menandakan resit
  /// sebagai sudah dicetak dalam pangkalan data.
  final int? jualanId;

  final bool bolehCetak;

  @override
  State<SkrinResit> createState() => _SkrinResitState();
}

class _SkrinResitState extends State<SkrinResit> {
  late bool _bolehCetak = widget.bolehCetak;
  bool _sibuk = false;
  bool _dicetak = false;

  @override
  void initState() {
    super.initState();
    _semakStatus();
  }

  /// Kalau resit ini dibuka dari sejarah, baca status cetak sebenar
  /// dari pangkalan data — jangan andaikan ia belum dicetak.
  Future<void> _semakStatus() async {
    if (widget.jualanId == null) return;
    final r = await Db.resitMengikutId(widget.jualanId!);
    if (r == null || !mounted) return;
    final j = r['jualan'] as Map<String, Object?>;
    final sudah = (j['dicetak'] as int?) == 1;
    setState(() {
      _dicetak = sudah;
      // resit lama yang sudah dicetak: jangan tawarkan cetak lagi
      // sebagai keutamaan, tetapi masih benarkan kalau perlu
      _bolehCetak = widget.bolehCetak;
    });
  }

  double get _jumlah => widget.items.fold<double>(
      0, (s, it) => s + (it['harga'] as double) * (it['qty'] as int));

  int get _bil =>
      widget.items.fold<int>(0, (s, it) => s + (it['qty'] as int));

  Future<void> _cetak() async {
    setState(() => _sibuk = true);
    try {
      final sedia = await Printer.sedia();
      if (!sedia) {
        _pesan('Printer belum disambung. Pair dalam Settings Bluetooth.');
        return;
      }
      await Printer.cetakResit(
        namaKedai: widget.namaKedai,
        barisAlamat: widget.barisAlamat,
        noResit: widget.noResit,
        masa: widget.masa,
        items: widget.items,
      );
      if (widget.jualanId != null) {
        await Db.tandakanDicetak(widget.jualanId!);
      }
      if (!mounted) return;
      setState(() {
        _dicetak = true;
        _bolehCetak = false;
      });
      _pesan('Resit dicetak');
    } catch (e) {
      _pesan('Cetak gagal: $e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  void _pesan(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00');
    final namaKedai = widget.namaKedai;
    final noResit = widget.noResit;
    final masa = widget.masa;

    return Scaffold(
      appBar: AppBar(
        title: Text('Resit #$noResit'),
        actions: [
          if (_dicetak)
            IconButton(
              tooltip: 'Cetak sekali lagi',
              icon: const Icon(Icons.print_outlined),
              onPressed: _sibuk ? null : _cetak,
            ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
      body: Column(
        children: [
          // ---- nota untuk pelanggan ----
          if (!_dicetak)
            Container(
              width: double.infinity,
              color: Colors.amber.shade100,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.photo_camera_outlined, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Resit ini belum dicetak. Pelanggan boleh ambil '
                      'gambar skrin ini sebagai bukti pembelian.',
                      style:
                          TextStyle(fontSize: 13, color: Colors.brown.shade800),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              width: double.infinity,
              color: Colors.green.shade50,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline,
                      size: 20, color: Colors.green),
                  const SizedBox(width: 10),
                  Text('Resit sudah dicetak',
                      style: TextStyle(
                          fontSize: 13, color: Colors.green.shade800)),
                ],
              ),
            ),

          // ---- resit ----
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 360),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.grey.shade300),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // kepala
                      Text(
                        namaKedai,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (widget.barisAlamat.isNotEmpty)
                        Text(
                          widget.barisAlamat,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade600),
                        ),
                      const SizedBox(height: 16),
                      const _GarisPutus(),

                      _baris('Tarikh',
                          DateFormat('dd/MM/yyyy').format(masa)),
                      _baris('Masa', DateFormat('HH:mm').format(masa)),
                      _baris('No. Resit', '#$noResit'),
                      const SizedBox(height: 12),
                      const _GarisPutus(),

                      // item
                      ...widget.items.map((it) {
                        final qty = it['qty'] as int;
                        final harga = it['harga'] as double;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                it['nama'] as String,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'monospace',
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '  ${fmt.format(harga)} x $qty',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade700,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                  Text(
                                    fmt.format(harga * qty),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),

                      const SizedBox(height: 12),
                      const _GarisPutus(),

                      // jumlah
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'JUMLAH  ($_bil item)',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                              ),
                            ),
                            Text(
                              'RM ${fmt.format(_jumlah)}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),

                      const _GarisPutus(),
                      const SizedBox(height: 16),
                      const Text(
                        'Terima kasih',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontFamily: 'monospace',
                        ),
                      ),
                      const Text(
                        'Silalah datang lagi',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Resit tidak dicetak',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade500,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ---- butang ----
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (_bolehCetak) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _sibuk ? null : _cetak,
                        icon: _sibuk
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.print),
                        label: const Text('Cetak'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Selesai'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _baris(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
          Text(nilai,
              style: const TextStyle(
                  fontSize: 13, fontFamily: 'monospace')),
        ],
      ),
    );
  }
}

/// Garis putus-putus seperti resit kertas.
class _GarisPutus extends StatelessWidget {
  const _GarisPutus();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, c) {
        const dash = 4.0;
        const gap = 3.0;
        final n = (c.maxWidth / (dash + gap)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            n,
            (_) => Container(
              width: dash,
              height: 1,
              color: Colors.grey.shade400,
            ),
          ),
        );
      },
    );
  }
}
