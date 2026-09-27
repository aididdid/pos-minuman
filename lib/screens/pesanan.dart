import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/db.dart';
import '../data/printer.dart';
import '../data/teks.dart';
import 'resit.dart';
import 'sejarah.dart';

/// Susun atur responsif.
///
/// Telefon  — satu lajur: menu penuh, cart dalam panel boleh buka.
/// Tablet   — dua lajur: menu kiri, cart kanan.
///
/// Ambang mesti mengambil kira KEDUA-DUA lebar dan tinggi.
/// Telefon moden dalam landskap boleh jadi 1280px lebar tetapi
/// hanya 600px tinggi — lebar sahaja akan salah menganggapnya tablet.
class SusunAtur {
  static bool telefon(BuildContext c) {
    final s = MediaQuery.sizeOf(c);
    // tablet mendatar: lebar besar DAN tinggi cukup
    if (s.width >= 900 && s.height >= 700) return false;
    // tablet menegak: lebar sederhana DAN tinggi besar
    if (s.width >= 700 && s.height >= 900) return false;
    return true;
  }

  static bool landskap(BuildContext c) =>
      MediaQuery.of(c).orientation == Orientation.landscape;
}

/// Skrin pesanan — satu ketukan = satu gelas.
///
/// CETAK tidak wajib. Kalau printer tiada, pesanan tetap disimpan
/// dan resit dipapar di skrin untuk pelanggan ambil gambar.
class SkrinPesanan extends StatefulWidget {
  const SkrinPesanan({super.key});

  @override
  State<SkrinPesanan> createState() => SkrinPesananState();
}

class SkrinPesananState extends State<SkrinPesanan> {
  final _fmt = NumberFormat('#,##0.00');

  List<Map<String, Object?>> _menu = [];
  final Map<String, Map<String, dynamic>> _cart = {};

  double _jualanHari = 0;
  int _bilHari = 0;
  int _belumDicetak = 0;
  bool _printerSedia = false;
  bool _sibuk = false;

  // tetapan printer semasa (jenis, ip, port, saiz kertas, nama kedai)
  Map<String, Object?> _tp = {};

  /// Untuk telefon — panel cart boleh dibuka/tutup.
  bool _cartTerbuka = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final menu = await Db.senaraiMenu();
    final hari = await Db.jumlahHariIni();
    final belum = await Db.bilanganBelumDicetak();
    final tp = await Db.tetapan();
    bool sedia = false;
    try {
      sedia = await Printer.sediaIkutJenis(
        jenis: (tp['jenis_printer'] as String?) ?? 'bluetooth',
        ip: (tp['ip_printer'] as String?) ?? '',
        port: (tp['port_printer'] as int?) ?? 9100,
      );
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _menu = menu;
      _tp = tp;
      _jualanHari = hari['jumlah'] ?? 0;
      _bilHari = (hari['bil'] ?? 0).toInt();
      _belumDicetak = belum;
      _printerSedia = sedia;
    });
  }

  /// Dipanggil dari SkrinUtama bila tab Pesanan ditekan —
  /// supaya jumlah hari ini dan keadaan printer sentiasa terkini.
  void muatSemula() => _muat();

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
    _pesan(T.pesananDibatalkan);
  }

  List<Map<String, dynamic>> get _itemsCart => _cart.entries
      .map((e) => {
            'nama': e.key,
            'harga': e.value['harga'] as double,
            'qty': e.value['qty'] as int,
          })
      .toList();

  /// Selesaikan pesanan — simpan, kemudian papar resit.
  Future<void> _selesaikan({required bool cetak}) async {
    if (_cart.isEmpty) {
      _pesan(T.tiadaItem);
      return;
    }

    setState(() => _sibuk = true);
    try {
      final namaKedai = (_tp['nama_kedai'] as String?) ?? 'KEDAI MINUMAN';
      final alamat = (_tp['baris_alamat'] as String?) ?? '';
      final saiz = (_tp['saiz_kertas'] as int?) ?? 58;

      final noResit = await Db.noResitSeterusnya();
      final items = _itemsCart;
      final masa = DateTime.now();

      var berjayaCetak = false;

      if (cetak && _printerSedia) {
        try {
          final bytes = await Printer.binaResit(
            namaKedai: namaKedai,
            barisAlamat: alamat,
            noResit: noResit,
            masa: masa,
            items: items,
            saizKertas: saiz,
            barisKaki: (_tp['kaki_resit'] as String?) ?? 'Terima kasih',
          );
          await Printer.hantar(
            bytes,
            jenis: (_tp['jenis_printer'] as String?) ?? 'bluetooth',
            ip: (_tp['ip_printer'] as String?) ?? '',
            port: (_tp['port_printer'] as int?) ?? 9100,
          );
          berjayaCetak = true;
        } catch (e) {
          _pesan(T.cetakGagalDisimpan);
        }
      }

      final jualanId = await Db.simpanJualan(
        noResit: noResit,
        items: items,
        dicetak: berjayaCetak ? 1 : 0,
        masa: masa,
      );

      if (!mounted) return;
      setState(() {
        _cart.clear();
        _cartTerbuka = false;
      });
      await _muat();

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SkrinResit(
            namaKedai: namaKedai,
            barisAlamat: alamat,
            noResit: noResit,
            masa: masa,
            items: items,
            jualanId: jualanId,
            bolehCetak: !berjayaCetak,
          ),
        ),
      );
      await _muat();
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _cetakSemula() async {
    setState(() => _sibuk = true);
    try {
      final resit = await Db.resitTerakhir();
      if (resit == null) {
        _pesan(T.tiadaResitCetakSemula);
        return;
      }
      final namaKedai = (_tp['nama_kedai'] as String?) ?? 'KEDAI MINUMAN';
      final alamat = (_tp['baris_alamat'] as String?) ?? '';

      final j = resit['jualan'] as Map<String, Object?>;
      final butiran = (resit['butiran'] as List)
          .map((b) => {
                'nama': (b as Map)['nama'],
                'harga': (b['harga'] as num).toDouble(),
                'qty': (b['qty'] as num).toInt(),
              })
          .toList();
      final masa = DateTime.parse(j['masa'] as String);
      final noResit = (j['no_resit'] as num).toInt();

      if (!_printerSedia) {
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SkrinResit(
              namaKedai: namaKedai,
              barisAlamat: alamat,
              noResit: noResit,
              masa: masa,
              items: butiran,
              jualanId: j['id'] as int,
            ),
          ),
        );
        return;
      }

      final bytes = await Printer.binaResit(
        namaKedai: namaKedai,
        barisAlamat: alamat,
        noResit: noResit,
        masa: masa,
        items: butiran,
        saizKertas: (_tp['saiz_kertas'] as int?) ?? 58,
        barisKaki: (_tp['kaki_resit'] as String?) ?? 'Terima kasih',
      );
      await Printer.hantar(
        bytes,
        jenis: (_tp['jenis_printer'] as String?) ?? 'bluetooth',
        ip: (_tp['ip_printer'] as String?) ?? '',
        port: (_tp['port_printer'] as int?) ?? 9100,
      );
      await Db.tandakanDicetak(j['id'] as int);
      _pesan('${T.resitDicetakSemula} #\$noResit');
      await _muat();
    } catch (e) {
      _pesan('${T.gagal}: \$e');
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

  // ============================================================
  // UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final telefon = SusunAtur.telefon(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(T.pesanan),
        actions: [
          IconButton(
            tooltip: 'Sejarah pesanan',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SkrinSejarah()),
            ),
          ),
          if (_belumDicetak > 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Chip(
                  avatar: const Icon(Icons.print_disabled, size: 14),
                  label: Text('$_belumDicetak',
                      style: const TextStyle(fontSize: 11)),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('RM ${_fmt.format(_jualanHari)}',
                    style: TextStyle(
                        fontSize: telefon ? 14 : 15,
                        fontWeight: FontWeight.bold)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _printerSedia ? Icons.print : Icons.print_disabled,
                      size: 11,
                      color: _printerSedia ? Colors.green : Colors.grey,
                    ),
                    const SizedBox(width: 3),
                    Text('$_bilHari ${T.resitKecil}',
                        style: const TextStyle(fontSize: 10)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      body: telefon ? _susunTelefon() : _susunTablet(),
      // telefon: bar bawah dengan jumlah + butang
      bottomNavigationBar: telefon ? _barTelefon() : null,
    );
  }

  // ============================================================
  // TELEFON — satu lajur, cart dalam panel boleh buka
  // ============================================================

  Widget _susunTelefon() {
    return Stack(
      children: [
        _gridMenu(crossAxisExtent: 160),

        // panel cart — naik dari bawah bila dibuka
        if (_cartTerbuka && _cart.isNotEmpty)
          Positioned.fill(
            child: GestureDetector(
              onTap: () => setState(() => _cartTerbuka = false),
              child: Container(color: Colors.black54),
            ),
          ),
        if (_cartTerbuka && _cart.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.7),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(18)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // pemegang
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Text('${T.pesanan} ($_bilCart ${T.item})',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () =>
                              setState(() => _cartTerbuka = false),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(child: _senaraiCart()),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _barisJumlah(),
                        const SizedBox(height: 10),
                        _butangUtama(),
                        const SizedBox(height: 8),
                        _butangKecil(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// Bar bawah untuk telefon — nampak jumlah sentiasa.
  Widget _barTelefon() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          border: Border(top: BorderSide(color: Colors.grey.shade300)),
        ),
        child: Row(
          children: [
            // butang buka cart
            Expanded(
              child: InkWell(
                onTap: _cart.isEmpty
                    ? null
                    : () => setState(() => _cartTerbuka = !_cartTerbuka),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    children: [
                      Badge(
                        isLabelVisible: _bilCart > 0,
                        label: Text('$_bilCart'),
                        child: const Icon(Icons.shopping_cart_outlined,
                            size: 26),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(T.jumlah,
                              style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade600)),
                          Text('RM ${_fmt.format(_jumlahCart)}',
                              style: const TextStyle(
                                  fontSize: 19, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // butang selesai — boleh terus tekan tanpa buka cart
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: (_sibuk || _cart.isEmpty)
                    ? null
                    : () => _selesaikan(cetak: _printerSedia),
                icon: _sibuk
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(_printerSedia
                        ? Icons.print
                        : Icons.check_circle_outline),
                label: Text(_printerSedia ? T.cetakResit : T.selesaiHuruf),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // TABLET — dua lajur
  // ============================================================

  Widget _susunTablet() {
    return Row(
      children: [
        Expanded(flex: 3, child: _gridMenu(crossAxisExtent: 220)),
        Container(
          width: 340,
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                width: double.infinity,
                child: Text(T.pesananSemasa,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              const Divider(height: 1),
              Expanded(child: _senaraiCart()),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _barisJumlah(),
                    const SizedBox(height: 12),
                    _butangUtama(),
                    if (!_printerSedia)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          T.printerTiadaResitSkrin,
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey.shade600),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    const SizedBox(height: 8),
                    _butangKecil(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // KOMPONEN KONGSI
  // ============================================================

  Widget _gridMenu({required double crossAxisExtent}) {
    if (_menu.isEmpty) {
      return Center(
          child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(T.tiadaMenuTambah, textAlign: TextAlign.center),
      ));
    }
    return GridView.builder(
      padding: const EdgeInsets.all(10),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: crossAxisExtent,
        childAspectRatio: 1.35,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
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
    );
  }

  Widget _senaraiCart() {
    if (_cart.isEmpty) {
      return Center(
          child: Text(T.tekanMenu,
              style: const TextStyle(color: Colors.grey)));
    }
    return ListView(
      shrinkWrap: true,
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
                onPressed: () => _tambah({'nama': nama, 'harga': harga}),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _barisJumlah() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('${T.jumlah}  ($_bilCart ${T.item})',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        Text('RM ${_fmt.format(_jumlahCart)}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _butangUtama() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        onPressed:
            _sibuk ? null : () => _selesaikan(cetak: _printerSedia),
        icon: _sibuk
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(_printerSedia ? Icons.print : Icons.check_circle_outline),
        label: Text(
          _printerSedia ? T.cetakResit : T.simpanPesanan,
          style: const TextStyle(fontSize: 16),
        ),
      ),
    );
  }

  Widget _butangKecil() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _sibuk ? null : _batal,
            child: Text(T.batal),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            onPressed: _sibuk ? null : _cetakSemula,
            child: Text(T.cetakSemula),
          ),
        ),
      ],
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
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                nama,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text('RM ${fmt.format(harga)}',
                  style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}
