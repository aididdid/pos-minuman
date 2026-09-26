import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../data/db.dart';
import '../data/printer.dart';

/// Tetapan — urus printer, menu, dan maklumat kedai.
///
/// Susunan: PRINTER dahulu (paling kerap digunakan), kemudian MENU.
/// Menu ada kotak carian supaya senarai panjang tidak menyusahkan.
class SkrinTetapan extends StatefulWidget {
  const SkrinTetapan({super.key});

  @override
  State<SkrinTetapan> createState() => SkrinTetapanState();
}

class SkrinTetapanState extends State<SkrinTetapan> {
  final _fmt = NumberFormat('#,##0.00');
  final _carianCtl = TextEditingController();

  List<Map<String, Object?>> _menu = [];
  List<Map<String, Object?>> _ditapis = [];
  Map<String, Object?> _tetapan = {};

  // ---- keadaan printer ----
  List<BluetoothInfo> _paired = [];
  List<BluetoothInfo> _pairedDitapis = [];
  String? _macTerpilih;
  bool _btHidup = false;
  bool _adaKebenaran = true;
  bool _tersambung = false;
  bool _sibuk = false;

  /// Kad printer boleh ditutup — supaya menu boleh dicapai.
  /// Ditutup automatik bila printer sudah tersambung.
  bool _printerTerbuka = true;

  final _carianPrinterCtl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _muat();
    _semakPrinter();
    _carianCtl.addListener(_tapisan);
    _carianPrinterCtl.addListener(_tapisanPrinter);
  }

  @override
  void dispose() {
    _carianCtl.dispose();
    _carianPrinterCtl.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    final m = await Db.senaraiMenu();
    final t = await Db.tetapan();
    if (!mounted) return;
    setState(() {
      _menu = m;
      _tetapan = t;
      _tapisan();
    });
  }

  Future<void> _muatTetapan() async {
    final t = await Db.tetapan();
    if (!mounted) return;
    setState(() => _tetapan = t);
  }

  /// Dipanggil dari SkrinUtama bila tab Tetapan ditekan.
  void muatSemula() {
    _muat();
    _semakPrinter();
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

  // ============================================================
  // PRINTER
  // ============================================================

  Future<void> _semakPrinter() async {
    final kebenaran = await Printer.adaKebenaran();
    final hidup = kebenaran ? await Printer.bluetoothHidup() : false;
    final tersambung = hidup ? await Printer.sedia() : false;
    final senarai = hidup ? await Printer.senaraiPaired() : <BluetoothInfo>[];
    if (!mounted) return;
    setState(() {
      _adaKebenaran = kebenaran;
      _btHidup = hidup;
      _tersambung = tersambung;
      _paired = senarai;
      // kalau sudah tersambung, tutup kad supaya menu boleh dicapai
      if (tersambung) _printerTerbuka = false;
      _tapisanPrinter();
    });
  }

  /// Tapis senarai peranti Bluetooth.
  ///
  /// Peranti yang di-pair termasuk fon kepala, kereta, jam — bukan
  /// printer. Kalau senarai panjang, menu di bawah tertolak keluar
  /// skrin. Kita tunjukkan calon printer dahulu, dan selebihnya
  /// hanya bila dicari.
  void _tapisanPrinter() {
    final q = _carianPrinterCtl.text.trim().toLowerCase();

    bool nampakMacamPrinter(BluetoothInfo p) {
      final n = p.name.toLowerCase();
      // nama yang biasanya BUKAN printer
      const bukanPrinter = [
        'melo', 'buds', 'airpod', 'headphone', 'headset',
        'car-kit', 'car kit', 'proton', 'perodua', 'tripod',
        'watch', 'band', 'speaker', 'soundbar', 'tv',
        'pc', 'laptop', 'note', 'phone', 'redmi', 'oppo',
        'vivo', 'samsung', 'iphone', 'honor', 'realme',
      ];
      for (final b in bukanPrinter) {
        if (n.contains(b)) return false;
      }
      return true;
    }

    setState(() {
      if (q.isEmpty) {
        _pairedDitapis = _paired.where(nampakMacamPrinter).toList();
        // kalau tiada calon langsung, tunjuk semua
        if (_pairedDitapis.isEmpty) _pairedDitapis = _paired;
      } else {
        _pairedDitapis = _paired
            .where((p) =>
                p.name.toLowerCase().contains(q) ||
                p.macAdress.toLowerCase().contains(q))
            .toList();
      }
    });
  }

  Future<void> _sambung(String mac) async {
    setState(() => _sibuk = true);
    try {
      final ok = await Printer.sambung(mac);
      if (!mounted) return;
      setState(() => _macTerpilih = mac);
      await _semakPrinter();
      _pesan(ok ? 'Printer disambung' : 'Gagal sambung printer');
    } catch (e) {
      _pesan('Gagal: $e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _putus() async {
    setState(() => _sibuk = true);
    try {
      await Printer.putus();
      await _semakPrinter();
      _pesan('Printer diputuskan');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _ujian() async {
    setState(() => _sibuk = true);
    try {
      await Printer.cetakUjian();
      _pesan('Ujian dihantar ke printer');
    } catch (e) {
      _pesan('Gagal cetak ujian: $e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  // ============================================================
  // MENU
  // ============================================================

  Future<void> _borangMenu({Map<String, Object?>? sedia}) async {
    final namaCtl = TextEditingController(text: sedia?['nama'] as String? ?? '');
    final hargaCtl = TextEditingController(
        text: sedia == null ? '' : (sedia['harga'] as num).toStringAsFixed(2));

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
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Contoh: 2.00 atau 2.50',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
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
    // buang apa-apa selain digit dan titik — elak koma/simbol merosakkan harga
    final bersih = hargaCtl.text.trim().replaceAll(RegExp(r'[^0-9.]'), '');
    final harga = double.tryParse(bersih);

    if (nama.isEmpty) {
      _pesan('Nama minuman mesti diisi');
      return;
    }
    if (harga == null || harga <= 0) {
      _pesan('Harga tidak sah. Contoh: 2.00');
      return;
    }
    if (harga > 1000) {
      _pesan('Harga melebihi RM1,000 — semak semula');
      return;
    }

    if (sedia == null) {
      await Db.tambahMenu(nama, harga);
    } else {
      await Db.kemasMenu(sedia['id'] as int, nama, harga);
    }
    await _muat();
    _pesan('Disimpan');
  }

  Future<void> _buang(Map<String, Object?> item) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buang menu?'),
        content: Text('"${item['nama']}" tidak lagi muncul di skrin pesanan.\n\n'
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

  void _pesan(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tetapan'),
        actions: [
          IconButton(
            tooltip: 'Semak semula printer',
            icon: const Icon(Icons.refresh),
            onPressed: _semakPrinter,
          ),
        ],
      ),
      body: Column(
        children: [
          // ================================================
          // KEDAI — nama pada resit & laporan
          // ================================================
          _kadKedai(),

          const Divider(height: 1),

          // ================================================
          // PRINTER
          // ================================================
          _kadPrinter(),

          const Divider(height: 1),

          // ================================================
          // MENU
          // ================================================
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Text('MENU',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                      color: Theme.of(context).colorScheme.primary,
                    )),
                const SizedBox(width: 8),
                Text('(${_menu.length} item)',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade600)),
                const Spacer(),
                FilledButton.tonalIcon(
                  onPressed: () => _borangMenu(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
              ],
            ),
          ),

          // kotak carian
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _carianCtl,
              decoration: InputDecoration(
                hintText: 'Cari menu...',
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

          // senarai menu — kotak dengan skrol sendiri
          Expanded(
            child: _ditapis.isEmpty
                ? Center(
                    child: Text(
                      _menu.isEmpty
                          ? 'Tiada menu. Tekan Tambah.'
                          : 'Tiada menu sepadan dengan carian.',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: _ditapis.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (ctx, i) {
                      final it = _ditapis[i];
                      return ListTile(
                        dense: true,
                        title: Text(it['nama'] as String),
                        subtitle: Text(
                            'RM ${_fmt.format((it['harga'] as num).toDouble())}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _borangMenu(sedia: it),
                            ),
                            IconButton(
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

  // ============================================================
  // KAD KEDAI — nama, alamat, kaki resit, saiz kertas
  // ============================================================

  Widget _kadKedai() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.storefront_outlined,
                  size: 20, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text('KEDAI',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: Theme.of(context).colorScheme.primary,
                  )),
              const Spacer(),
              TextButton.icon(
                onPressed: _borangKedai,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Ubah'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 32),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _tetapan['nama_kedai'] as String? ?? 'KEDAI MINUMAN',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          if ((_tetapan['baris_alamat'] as String? ?? '').isNotEmpty)
            Text(
              _tetapan['baris_alamat'] as String,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          const SizedBox(height: 4),
          Text(
            'Nama ini muncul pada resit dan laporan.',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Future<void> _borangKedai() async {
    final namaCtl =
        TextEditingController(text: _tetapan['nama_kedai'] as String? ?? '');
    final alamatCtl = TextEditingController(
        text: _tetapan['baris_alamat'] as String? ?? '');
    final kakiCtl = TextEditingController(
        text: _tetapan['kaki_resit'] as String? ?? 'Terima kasih');
    int saiz = (_tetapan['saiz_kertas'] as int?) ?? 58;

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Maklumat Kedai'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: namaCtl,
                  decoration: const InputDecoration(
                    labelText: 'Nama kedai',
                    hintText: 'Contoh: Kedai Minuman Pak Ali',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: alamatCtl,
                  decoration: const InputDecoration(
                    labelText: 'Baris alamat (pilihan)',
                    hintText: 'Contoh: Medan Selera Seksyen 7',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: kakiCtl,
                  decoration: const InputDecoration(
                    labelText: 'Baris bawah resit',
                    hintText: 'Terima kasih',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Saiz kertas:'),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 58, label: Text('58mm')),
                          ButtonSegment(value: 80, label: Text('80mm')),
                        ],
                        selected: {saiz},
                        onSelectionChanged: (s) =>
                            setSt(() => saiz = s.first),
                      ),
                    ),
                  ],
                ),
              ],
            ),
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
      ),
    );

    if (simpan != true) return;

    final nama = namaCtl.text.trim();
    if (nama.isEmpty) {
      _pesan('Nama kedai tidak boleh kosong');
      return;
    }

    await Db.simpanTetapan(
      namaKedai: nama,
      barisAlamat: alamatCtl.text.trim(),
      kakiResit: kakiCtl.text.trim().isEmpty ? 'Terima kasih' : kakiCtl.text.trim(),
      saizKertas: saiz,
    );
    await _muatTetapan();
    _pesan('Maklumat kedai disimpan');
  }

  Widget _kadPrinter() {
    return Container(
      width: double.infinity,
      color: _tersambung
          ? Colors.green.shade50
          : Theme.of(context).colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _tersambung ? Icons.print : Icons.print_disabled,
                size: 20,
                color: _tersambung ? Colors.green.shade700 : Colors.grey,
              ),
              const SizedBox(width: 8),
              Text('PRINTER',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: Theme.of(context).colorScheme.primary,
                  )),
              const Spacer(),
              // penunjuk keadaan
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _tersambung
                      ? Colors.green.shade600
                      : Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _tersambung
                      ? 'TERSAMBUNG'
                      : (!_adaKebenaran
                          ? 'PERLU KEBENARAN'
                          : (_btHidup ? 'BELUM SAMBUNG' : 'BLUETOOTH MATI')),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (!_adaKebenaran)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aplikasi perlu kebenaran Bluetooth.',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.orange.shade900),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tekan butang refresh di atas — Android akan tanya '
                  'kebenaran "Nearby devices". Pilih Benarkan.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            )
          else if (!_btHidup)
            Text(
              'Hidupkan Bluetooth pada peranti ini dahulu.',
              style: TextStyle(fontSize: 13, color: Colors.red.shade700),
            )
          else if (_paired.isEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tiada printer di-pair.',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.orange.shade800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pair printer dalam Settings Bluetooth Android dahulu, '
                  'kemudian tekan butang refresh di atas.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              ],
            )
          else ...[
            // senarai boleh skrol sendiri, tinggi terhad — supaya
            // menu di bawah TIDAK tertolak keluar skrin
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // carian peranti (kalau senarai panjang)
                  if (_paired.length > 4)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TextField(
                        controller: _carianPrinterCtl,
                        decoration: InputDecoration(
                          hintText: 'Cari peranti...',
                          prefixIcon: const Icon(Icons.search, size: 18),
                          isDense: true,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                  Flexible(
                    child: _pairedDitapis.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                'Tiada peranti sepadan carian.\n'
                                'Kalau printer tidak kelihatan, pair ia '
                                'dalam Settings Bluetooth dahulu.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey.shade700),
                              ),
                            ),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: _pairedDitapis.length,
                            itemBuilder: (ctx, i) {
                              final p = _pairedDitapis[i];
                              final dipilih = _macTerpilih == p.macAdress;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: InkWell(
                                  onTap: _sibuk
                                      ? null
                                      : () => _sambung(p.macAdress),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: dipilih
                                          ? Colors.green.shade100
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: dipilih
                                            ? Colors.green.shade400
                                            : Colors.grey.shade300,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          dipilih
                                              ? Icons.check_circle
                                              : Icons.print_outlined,
                                          size: 18,
                                          color: dipilih
                                              ? Colors.green.shade700
                                              : Colors.grey,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            p.name.isEmpty
                                                ? p.macAdress
                                                : p.name,
                                            style:
                                                const TextStyle(fontSize: 14),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Text(
                                          p.macAdress,
                                          style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey.shade600),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),

            if (_paired.length > _pairedDitapis.length &&
                _carianPrinterCtl.text.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${_paired.length - _pairedDitapis.length} peranti lain '
                  'disembunyikan — taip nama untuk cari.',
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ),

            const SizedBox(height: 8),
            Row(
              children: [
                if (_tersambung)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _sibuk ? null : _ujian,
                      icon: const Icon(Icons.receipt_long, size: 18),
                      label: const Text('Cetak Ujian'),
                    ),
                  ),
                if (_tersambung) const SizedBox(width: 8),
                if (_tersambung)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _sibuk ? null : _putus,
                      icon: const Icon(Icons.link_off, size: 18),
                      label: const Text('Putus'),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
