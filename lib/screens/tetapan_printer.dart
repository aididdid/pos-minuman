import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../data/db.dart';
import '../data/printer.dart';
import '../data/printer_wifi.dart';
import '../data/teks.dart';

/// Halaman Printer — pilih Bluetooth atau WiFi.
///
/// Bluetooth: senarai peranti yang sudah di-pair.
/// WiFi      : taip alamat IP printer, kemudian uji sambungan.
class SkrinTetapanPrinter extends StatefulWidget {
  const SkrinTetapanPrinter({super.key});

  @override
  State<SkrinTetapanPrinter> createState() => _SkrinTetapanPrinterState();
}

class _SkrinTetapanPrinterState extends State<SkrinTetapanPrinter> {
  // ---- pilihan jenis ----
  String _jenis = 'bluetooth';

  // ---- bluetooth ----
  final _carianCtl = TextEditingController();
  List<BluetoothInfo> _semua = [];
  List<BluetoothInfo> _ditapis = [];
  String? _macTerpilih;
  bool _btHidup = false;
  bool _adaKebenaran = true;
  bool _btTersambung = false;

  // ---- wifi ----
  final _ipCtl = TextEditingController();
  final _portCtl = TextEditingController(text: '9100');
  String? _wifiStatus;
  bool _wifiOk = false;

  bool _sibuk = false;
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _carianCtl.addListener(_tapisan);
    _muat();
  }

  @override
  void dispose() {
    _carianCtl.dispose();
    _ipCtl.dispose();
    _portCtl.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() => _memuat = true);
    final t = await Db.tetapan();
    _jenis = (t['jenis_printer'] as String?) ?? 'bluetooth';
    _ipCtl.text = (t['ip_printer'] as String?) ?? '';
    _portCtl.text = ((t['port_printer'] as int?) ?? 9100).toString();

    final kebenaran = await Printer.adaKebenaran();
    final hidup = kebenaran ? await Printer.bluetoothHidup() : false;
    final tersambung = hidup ? await Printer.sedia() : false;
    final senarai = hidup ? await Printer.senaraiPaired() : <BluetoothInfo>[];

    if (!mounted) return;
    setState(() {
      _adaKebenaran = kebenaran;
      _btHidup = hidup;
      _btTersambung = tersambung;
      _semua = senarai;
      _memuat = false;
      _tapisan();
    });

    // kalau wifi, uji sambungan automatik
    if (_jenis == 'wifi' && _ipCtl.text.trim().isNotEmpty) {
      await _ujiWifi(simpanSahaja: true);
    }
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

  // ============================================================
  // SIMPAN JENIS
  // ============================================================

  Future<void> _tukarJenis(String jenis) async {
    setState(() => _jenis = jenis);
    await Db.simpanPrinter(
      jenis: jenis,
      ip: _ipCtl.text.trim(),
      port: int.tryParse(_portCtl.text.trim()) ?? 9100,
    );
    if (jenis == 'wifi' && _ipCtl.text.trim().isNotEmpty) {
      await _ujiWifi();
    }
  }

  // ============================================================
  // BLUETOOTH
  // ============================================================

  Future<void> _sambungBt(BluetoothInfo p) async {
    setState(() => _sibuk = true);
    try {
      final ok = await Printer.sambung(p.macAdress);
      if (!mounted) return;
      setState(() => _macTerpilih = ok ? p.macAdress : null);
      await _muat();
      _pesan(ok ? '${T.tersambung}: ${p.name}' : T.gagalSambung);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  // ============================================================
  // WIFI
  // ============================================================

  Future<void> _ujiWifi({bool simpanSahaja = false}) async {
    final ip = _ipCtl.text.trim();
    final port = int.tryParse(_portCtl.text.trim()) ?? 9100;

    if (ip.isEmpty) {
      setState(() {
        _wifiOk = false;
        _wifiStatus = 'Masukkan alamat IP printer dahulu.';
      });
      return;
    }

    setState(() {
      _sibuk = true;
      _wifiStatus = 'Menguji $ip:$port ...';
    });

    final ralat = await PrinterWifi.ujiSambungan(ip: ip, port: port);

    await Db.simpanPrinter(jenis: 'wifi', ip: ip, port: port);

    if (!mounted) return;
    setState(() {
      _sibuk = false;
      _wifiOk = ralat == null;
      _wifiStatus = ralat ?? 'Printer menjawab. Sedia untuk cetak.';
    });

    if (!simpanSahaja && ralat == null) {
      _pesan('Printer WiFi disambung');
    }
  }

  // ============================================================
  // UJIAN CETAK
  // ============================================================

  Future<void> _cetakUjian() async {
    setState(() => _sibuk = true);
    try {
      final t = await Db.tetapan();
      final saiz = (t['saiz_kertas'] as int?) ?? 58;
      final nama = (t['nama_kedai'] as String?) ?? 'KEDAI MINUMAN';

      final info = _jenis == 'wifi'
          ? 'WiFi ${_ipCtl.text.trim()}:${_portCtl.text.trim()}'
          : 'Bluetooth';

      final bytes = await Printer.binaUjian(
        namaKedai: nama,
        saizKertas: saiz,
        info: info,
      );

      await Printer.hantar(
        bytes,
        jenis: _jenis,
        ip: _ipCtl.text.trim(),
        port: int.tryParse(_portCtl.text.trim()) ?? 9100,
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

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(T.printer),
        actions: [
          IconButton(
            tooltip: T.refresh,
            icon: const Icon(Icons.refresh),
            onPressed: _sibuk ? null : _muat,
          ),
        ],
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ---- pilih jenis ----
                Text(T.jenisSambungan,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                        value: 'bluetooth',
                        label: Text('Bluetooth'),
                        icon: Icon(Icons.bluetooth, size: 18)),
                    ButtonSegment(
                        value: 'wifi',
                        label: Text('WiFi'),
                        icon: Icon(Icons.wifi, size: 18)),
                  ],
                  selected: {_jenis},
                  onSelectionChanged: (s) => _tukarJenis(s.first),
                ),
                const SizedBox(height: 20),

                if (_jenis == 'bluetooth') _bahagianBluetooth() else _bahagianWifi(),

                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 12),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _sibuk ? null : _cetakUjian,
                    icon: const Icon(Icons.receipt_long, size: 18),
                    label: Text(T.cetakUjian),
                  ),
                ),
              ],
            ),
    );
  }

  // ------------------------------------------------------------
  // BLUETOOTH
  // ------------------------------------------------------------

  Widget _bahagianBluetooth() {
    if (!_adaKebenaran) {
      return _arahan(
        ikon: Icons.warning_amber_rounded,
        warna: Colors.orange.shade800,
        tajuk: T.kebenaranDiperlukan,
        isi: T.arahanKebenaran,
      );
    }
    if (!_btHidup) {
      return _arahan(
        ikon: Icons.bluetooth_disabled,
        warna: Colors.red.shade700,
        tajuk: T.bluetoothMati,
        isi: T.arahanBluetoothMati,
      );
    }
    if (_semua.isEmpty) {
      return _arahan(
        ikon: Icons.print_disabled,
        warna: Colors.orange.shade800,
        tajuk: T.tiadaPerantiPair,
        isi: T.arahanPair,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _carianCtl,
          decoration: InputDecoration(
            hintText: T.cariPeranti,
            prefixIcon: const Icon(Icons.search, size: 20),
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 10),
        ..._ditapis.map((p) {
          final dipilih = _macTerpilih == p.macAdress ||
              (_btTersambung && _macTerpilih == null);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: _sibuk ? null : () => _sambungBt(p),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: dipilih
                      ? Colors.green.shade50
                      : Theme.of(context).colorScheme.surfaceContainerHighest,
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
                      dipilih ? Icons.check_circle : Icons.print_outlined,
                      size: 20,
                      color:
                          dipilih ? Colors.green.shade700 : Colors.grey.shade600,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name.isEmpty ? T.tiadaNama : p.name,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w600)),
                          Text(p.macAdress,
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey.shade600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  // ------------------------------------------------------------
  // WIFI
  // ------------------------------------------------------------

  Widget _bahagianWifi() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _ipCtl,
          decoration: InputDecoration(
            labelText: T.alamatIpPrinter,
            hintText: '192.168.49.1',
            prefixIcon: const Icon(Icons.lan_outlined, size: 20),
            border: const OutlineInputBorder(),
          ),
          keyboardType: TextInputType.numberWithOptions(decimal: true),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _portCtl,
          decoration: const InputDecoration(
            labelText: 'Port',
            hintText: '9100',
            prefixIcon: Icon(Icons.settings_ethernet, size: 20),
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.tonalIcon(
            onPressed: _sibuk ? null : () => _ujiWifi(),
            icon: const Icon(Icons.network_check, size: 18),
            label: Text(T.ujiSambungan),
          ),
        ),

        if (_wifiStatus != null) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _wifiOk ? Colors.green.shade50 : Colors.orange.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _wifiOk ? Colors.green.shade300 : Colors.orange.shade300,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _wifiOk ? Icons.check_circle : Icons.info_outline,
                  size: 20,
                  color: _wifiOk
                      ? Colors.green.shade700
                      : Colors.orange.shade800,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _wifiStatus!,
                    style: TextStyle(
                      fontSize: 13,
                      color: _wifiOk
                          ? Colors.green.shade800
                          : Colors.orange.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.help_outline,
                      size: 18, color: Colors.blue.shade800),
                  const SizedBox(width: 8),
                  Text(T.caraSambungWifi,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade900)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                T.langkahWifi,
                style: TextStyle(fontSize: 12, color: Colors.blue.shade900),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _arahan({
    required IconData ikon,
    required Color warna,
    required String tajuk,
    required String isi,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(ikon, size: 44, color: warna),
          const SizedBox(height: 14),
          Text(tajuk,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.bold, color: warna)),
          const SizedBox(height: 8),
          Text(isi,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade800)),
        ],
      ),
    );
  }
}
