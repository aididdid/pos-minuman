import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../data/db.dart';
import '../data/printer.dart';
import '../data/teks.dart';

/// Halaman Printer — senarai peranti Bluetooth yang di-pair.
///
/// Peranti bukan-printer (fon kepala, kereta, jam) ditapis keluar
/// supaya senarai kekal pendek. Kotak carian membolehkan awak
/// cari peranti yang disembunyikan.
class SkrinTetapanPrinter extends StatefulWidget {
  const SkrinTetapanPrinter({super.key});

  @override
  State<SkrinTetapanPrinter> createState() => _SkrinTetapanPrinterState();
}

class _SkrinTetapanPrinterState extends State<SkrinTetapanPrinter> {
  final _carianCtl = TextEditingController();

  List<BluetoothInfo> _semua = [];
  List<BluetoothInfo> _ditapis = [];
  String? _macTerpilih;
  bool _btHidup = false;
  bool _adaKebenaran = true;
  bool _tersambung = false;
  bool _sibuk = false;
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _carianCtl.addListener(_tapisan);
    _semak();
  }

  @override
  void dispose() {
    _carianCtl.dispose();
    super.dispose();
  }

  Future<void> _semak() async {
    setState(() => _memuat = true);
    final kebenaran = await Printer.adaKebenaran();
    final hidup = kebenaran ? await Printer.bluetoothHidup() : false;
    final tersambung = hidup ? await Printer.sedia() : false;
    final senarai = hidup ? await Printer.senaraiPaired() : <BluetoothInfo>[];
    if (!mounted) return;
    setState(() {
      _adaKebenaran = kebenaran;
      _btHidup = hidup;
      _tersambung = tersambung;
      _semua = senarai;
      _memuat = false;
      _tapisan();
    });
  }

  /// Nama peranti yang hampir pasti BUKAN printer resit.
  static const _bukanPrinter = [
    'melo', 'buds', 'airpod', 'headphone', 'headset', 'earbud',
    'car-kit', 'car kit', 'carkit', 'proton', 'perodua', 'honda',
    'toyota', 'myvi', 'axia', 'bezza',
    'tripod', 'watch', 'band', 'speaker', 'soundbar',
    'tv', 'pc', 'laptop', 'note', 'phone', 'redmi', 'oppo',
    'vivo', 'samsung', 'iphone', 'honor', 'realme', 'xiaomi',
    'mouse', 'keyboard', 'gamepad', 'controller', 'selfie',
  ];

  bool _nampakMacamPrinter(BluetoothInfo p) {
    final n = p.name.toLowerCase();
    if (n.isEmpty) return true;
    for (final b in _bukanPrinter) {
      if (n.contains(b)) return false;
    }
    return true;
  }

  void _tapisan() {
    final q = _carianCtl.text.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _ditapis = _semua.where(_nampakMacamPrinter).toList();
        if (_ditapis.isEmpty) _ditapis = _semua;
      } else {
        _ditapis = _semua
            .where((p) =>
                p.name.toLowerCase().contains(q) ||
                p.macAdress.toLowerCase().contains(q))
            .toList();
      }
    });
  }

  Future<void> _sambung(BluetoothInfo p) async {
    setState(() => _sibuk = true);
    try {
      final ok = await Printer.sambung(p.macAdress);
      if (!mounted) return;
      setState(() => _macTerpilih = ok ? p.macAdress : null);
      await _semak();
      _pesan(ok ? '${T.tersambung}: ${p.name}' : T.gagalSambung);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _putus() async {
    setState(() => _sibuk = true);
    try {
      await Printer.putus();
      await _semak();
      _pesan(T.diputuskan);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _ujian() async {
    setState(() => _sibuk = true);
    try {
      final t = await Db.tetapan();
      await Printer.cetakUjian(
        namaKedai: (t['nama_kedai'] as String?) ?? 'KEDAI MINUMAN',
        saizKertas: (t['saiz_kertas'] as int?) ?? 58,
      );
      _pesan(T.ujianDihantar);
    } catch (e) {
      _pesan('${T.gagalCetakUjian}: $e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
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
        title: Text(T.printer),
        actions: [
          IconButton(
            tooltip: T.refresh,
            icon: const Icon(Icons.refresh),
            onPressed: _sibuk ? null : _semak,
          ),
        ],
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // ---- status ----
                Container(
                  width: double.infinity,
                  color: _tersambung
                      ? Colors.green.shade50
                      : Theme.of(context).colorScheme.surfaceContainerHighest,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        _tersambung ? Icons.print : Icons.print_disabled,
                        color:
                            _tersambung ? Colors.green.shade700 : Colors.grey,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _tersambung ? T.tersambung : T.belumTersambung,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: _tersambung
                                    ? Colors.green.shade800
                                    : Colors.grey.shade800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _tersambung
                                  ? T.sediaCetakResit
                                  : T.pilihPrinterBawah,
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                if (!_adaKebenaran)
                  _arahan(
                    ikon: Icons.warning_amber_rounded,
                    warna: Colors.orange.shade800,
                    tajuk: T.kebenaranDiperlukan,
                    isi: T.arahanKebenaran,
                  )
                else if (!_btHidup)
                  _arahan(
                    ikon: Icons.bluetooth_disabled,
                    warna: Colors.red.shade700,
                    tajuk: T.bluetoothMati,
                    isi: T.arahanBluetoothMati,
                  )
                else if (_semua.isEmpty)
                  _arahan(
                    ikon: Icons.print_disabled,
                    warna: Colors.orange.shade800,
                    tajuk: T.tiadaPerantiPair,
                    isi: T.arahanPair,
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: TextField(
                      controller: _carianCtl,
                      decoration: InputDecoration(
                        hintText: T.cariPeranti,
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

                  if (_semua.length > _ditapis.length &&
                      _carianCtl.text.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${_semua.length - _ditapis.length} ${T.perantiDisembunyikan}',
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey.shade600),
                        ),
                      ),
                    ),

                  Expanded(
                    child: _ditapis.isEmpty
                        ? Center(
                            child: Text(T.tiadaPerantiSepadan,
                                style: const TextStyle(color: Colors.grey)))
                        : ListView.separated(
                            padding: const EdgeInsets.all(12),
                            itemCount: _ditapis.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 6),
                            itemBuilder: (ctx, i) {
                              final p = _ditapis[i];
                              final dipilih = _macTerpilih == p.macAdress;
                              return InkWell(
                                onTap: _sibuk ? null : () => _sambung(p),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: dipilih
                                        ? Colors.green.shade100
                                        : Theme.of(context)
                                            .colorScheme
                                            .surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(10),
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
                                        size: 20,
                                        color: dipilih
                                            ? Colors.green.shade700
                                            : Colors.grey.shade600,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              p.name.isEmpty
                                                  ? T.tiadaNama
                                                  : p.name,
                                              style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600),
                                            ),
                                            Text(
                                              p.macAdress,
                                              style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey.shade600),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (dipilih)
                                        Text(T.aktif,
                                            style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.green.shade700)),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  if (_tersambung)
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _sibuk ? null : _ujian,
                                icon: const Icon(Icons.receipt_long, size: 18),
                                label: Text(T.cetakUjian),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _sibuk ? null : _putus,
                                icon: const Icon(Icons.link_off, size: 18),
                                label: Text(T.putus),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
    );
  }

  Widget _arahan({
    required IconData ikon,
    required Color warna,
    required String tajuk,
    required String isi,
  }) {
    return Expanded(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(ikon, size: 48, color: warna),
              const SizedBox(height: 16),
              Text(tajuk,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: warna)),
              const SizedBox(height: 8),
              Text(isi,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
            ],
          ),
        ),
      ),
    );
  }
}
