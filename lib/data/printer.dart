import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:intl/intl.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import 'printer_wifi.dart';

/// Cetak resit — menyokong Bluetooth dan WiFi.
///
/// Cara guna:
///   1.  Bina bait ESC/POS dengan [binaResit] (sama untuk kedua-dua)
///   2.  Hantar dengan [hantar] — ia pilih Bluetooth atau WiFi
///       ikut tetapan yang disimpan.
///
/// Nota Bluetooth: printer MESTI sudah di-pair dalam Settings >
/// Bluetooth Android. Bluetooth Classic perlu bonding di peringkat OS.
class Printer {
  // ============================================================
  // BLUETOOTH — semakan sambungan
  // ============================================================

  /// Semak sama ada kebenaran Bluetooth sudah diberi (Android 12+).
  ///
  /// Ini MESTI dipanggil dahulu. Tanpa kebenaran, Android
  /// melaporkan Bluetooth sebagai mati walaupun ia hidup.
  static Future<bool> adaKebenaran() async {
    try {
      return await PrintBluetoothThermal.isPermissionBluetoothGranted;
    } catch (_) {
      return false;
    }
  }

  /// Adakah Bluetooth hidup? Ambil kira kebenaran.
  static Future<bool> bluetoothHidup() async {
    try {
      if (!await adaKebenaran()) return false;
      return await PrintBluetoothThermal.bluetoothEnabled;
    } catch (_) {
      return false;
    }
  }

  /// Semak sama ada printer Bluetooth sudah tersambung.
  static Future<bool> sedia() async {
    try {
      if (!await bluetoothHidup()) return false;
      return await PrintBluetoothThermal.connectionStatus;
    } catch (_) {
      return false;
    }
  }

  /// Senarai printer yang sudah di-pair dengan peranti.
  ///
  /// Memanggil ini juga mencetuskan dialog kebenaran Android
  /// pada kali pertama.
  static Future<List<BluetoothInfo>> senaraiPaired() async {
    try {
      if (!await bluetoothHidup()) return [];
      return await PrintBluetoothThermal.pairedBluetooths;
    } catch (_) {
      return [];
    }
  }

  static Future<bool> sambung(String alamatMac) async {
    try {
      return await PrintBluetoothThermal.connect(macPrinterAddress: alamatMac);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> putus() async {
    try {
      return await PrintBluetoothThermal.disconnect;
    } catch (_) {
      return false;
    }
  }

  /// Nama printer Bluetooth yang sedang tersambung, kalau diketahui.
  static Future<String> namaTersambung() async {
    try {
      if (await PrintBluetoothThermal.connectionStatus) {
        final senarai = await senaraiPaired();
        for (final p in senarai) {
          return p.name.isEmpty ? p.macAdress : p.name;
        }
      }
    } catch (_) {}
    return '';
  }

  // ============================================================
  // BINA BAIT ESC/POS — sama untuk Bluetooth dan WiFi
  // ============================================================

  /// Bina arahan resit. Pulangkan senarai bait.
  static Future<List<int>> binaResit({
    required String namaKedai,
    required String barisAlamat,
    required int noResit,
    required DateTime masa,
    required List<Map<String, dynamic>> items,
    int saizKertas = 58,
    String barisKaki = 'Terima kasih',
    String barisKaki2 = 'Silalah datang lagi',
  }) async {
    final profil = await CapabilityProfile.load();
    final gen = Generator(
        saizKertas == 80 ? PaperSize.mm80 : PaperSize.mm58, profil);
    final fmt = NumberFormat('#,##0.00');
    final tarikh = DateFormat('dd/MM/yyyy  HH:mm').format(masa);

    List<int> bytes = [];

    bytes += gen.text(namaKedai,
        styles: const PosStyles(
            align: PosAlign.center, bold: true, height: PosTextSize.size2));
    if (barisAlamat.isNotEmpty) {
      bytes += gen.text(barisAlamat,
          styles: const PosStyles(align: PosAlign.center));
    }
    bytes += gen.hr();

    bytes += gen.row([
      PosColumn(text: tarikh, width: 7),
      PosColumn(
          text: '#$noResit',
          width: 5,
          styles: const PosStyles(align: PosAlign.right)),
    ]);
    bytes += gen.hr();

    double jumlah = 0;
    for (final it in items) {
      final nama = it['nama'] as String;
      final qty = it['qty'] as int;
      final harga = it['harga'] as double;
      final sub = harga * qty;
      jumlah += sub;

      bytes += gen.text('$nama  x$qty');
      bytes += gen.row([
        PosColumn(text: '  @ ${fmt.format(harga)}', width: 7),
        PosColumn(
            text: fmt.format(sub),
            width: 5,
            styles: const PosStyles(align: PosAlign.right)),
      ]);
    }

    bytes += gen.hr();
    bytes += gen.row([
      PosColumn(
          text: 'JUMLAH',
          width: 6,
          styles: const PosStyles(bold: true, height: PosTextSize.size2)),
      PosColumn(
          text: fmt.format(jumlah),
          width: 6,
          styles: const PosStyles(
              align: PosAlign.right, bold: true, height: PosTextSize.size2)),
    ]);

    bytes += gen.hr();
    bytes += gen.text(barisKaki, styles: const PosStyles(align: PosAlign.center));
    bytes += gen.text(barisKaki2, styles: const PosStyles(align: PosAlign.center));
    bytes += gen.feed(2);
    bytes += gen.cut();

    return bytes;
  }

  /// Bina teks ujian.
  static Future<List<int>> binaUjian({
    String namaKedai = 'KEDAI MINUMAN',
    int saizKertas = 58,
    String? info,
  }) async {
    final profil = await CapabilityProfile.load();
    final gen = Generator(
        saizKertas == 80 ? PaperSize.mm80 : PaperSize.mm58, profil);

    List<int> bytes = [];
    bytes += gen.text(namaKedai,
        styles: const PosStyles(align: PosAlign.center, bold: true));
    bytes += gen.hr();
    bytes += gen.text('UJIAN PRINTER / TEST PRINT',
        styles: const PosStyles(align: PosAlign.center));
    if (info != null && info.isNotEmpty) {
      bytes += gen.text(info, styles: const PosStyles(align: PosAlign.center));
    }
    bytes += gen.text('Sambungan berjaya / Connection OK',
        styles: const PosStyles(align: PosAlign.center));
    bytes += gen.feed(2);
    bytes += gen.cut();
    return bytes;
  }

  // ============================================================
  // HANTAR — pilih Bluetooth atau WiFi
  // ============================================================

  /// Hantar bait mengikut jenis printer yang ditetapkan.
  ///
  /// [jenis]  — 'bluetooth' atau 'wifi'
  /// [ip]     — diperlukan untuk wifi
  /// [port]   — lalai 9100
  static Future<void> hantar(
    List<int> bytes, {
    required String jenis,
    String ip = '',
    int port = 9100,
  }) async {
    if (jenis == 'wifi') {
      await PrinterWifi.hantar(bytes, ip: ip, port: port);
    } else {
      await PrintBluetoothThermal.writeBytes(bytes);
    }
  }

  /// Semak sama ada printer sedia, ikut jenis.
  ///
  /// Untuk WiFi, ia cuba sambung ke port printer — jadi ia
  /// mengesahkan IP betul, bukan sekadar tetapan disimpan.
  static Future<bool> sediaIkutJenis({
    required String jenis,
    String ip = '',
    int port = 9100,
  }) async {
    if (jenis == 'wifi') {
      if (ip.trim().isEmpty) return false;
      final ralat = await PrinterWifi.ujiSambungan(ip: ip, port: port);
      return ralat == null;
    }
    return sedia();
  }
}
