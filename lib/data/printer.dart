import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:intl/intl.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

/// Cetak resit ke printer thermal Bluetooth (ESC/POS).
///
/// PENTING — sebelum cetak, printer MESTI sudah di-pair dalam
/// Settings > Bluetooth Android. Bluetooth Classic perlu bonding
/// di peringkat OS, bukan dalam aplikasi.
class Printer {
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

  /// Semak sama ada printer sudah tersambung.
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

  /// Nama printer yang sedang tersambung, kalau dapat diketahui.
  static Future<String> namaTersambung() async {
    try {
      final senarai = await senaraiPaired();
      for (final p in senarai) {
        if (await PrintBluetoothThermal.connectionStatus) {
          return p.name.isEmpty ? p.macAdress : p.name;
        }
      }
    } catch (_) {}
    return '';
  }

  /// Bina dan hantar resit.
  ///
  /// [lebarKertas] — PaperSize.mm58 atau PaperSize.mm80
  static Future<void> cetakResit({
    required String namaKedai,
    required String barisAlamat,
    required int noResit,
    required DateTime masa,
    required List<Map<String, dynamic>> items,
    PaperSize lebarKertas = PaperSize.mm58,
    bool kakiResit = true,
    String barisKaki = 'Terima kasih',
  }) async {
    final profil = await CapabilityProfile.load();
    final gen = Generator(lebarKertas, profil);
    final fmt = NumberFormat('#,##0.00');
    final tarikh = DateFormat('dd/MM/yyyy  HH:mm').format(masa);

    List<int> bytes = [];

    // ---- kepala ----
    bytes += gen.text(namaKedai,
        styles: const PosStyles(align: PosAlign.center, bold: true, height: PosTextSize.size2));
    if (barisAlamat.isNotEmpty) {
      bytes += gen.text(barisAlamat,
          styles: const PosStyles(align: PosAlign.center));
    }
    bytes += gen.hr();

    bytes += gen.row([
      PosColumn(text: tarikh, width: 7),
      PosColumn(text: '#$noResit', width: 5, styles: const PosStyles(align: PosAlign.right)),
    ]);
    bytes += gen.hr();

    // ---- item ----
    double jumlah = 0;
    for (final it in items) {
      final nama = it['nama'] as String;
      final qty = it['qty'] as int;
      final harga = it['harga'] as double;
      final sub = harga * qty;
      jumlah += sub;

      // nama di baris sendiri (58mm terlalu sempit untuk sebaris)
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

    // ---- jumlah ----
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

    // ---- kaki ----
    if (kakiResit) {
      bytes += gen.hr();
      bytes += gen.text('Terima kasih',
          styles: const PosStyles(align: PosAlign.center));
      bytes += gen.text('Silalah datang lagi',
          styles: const PosStyles(align: PosAlign.center));
    }

    bytes += gen.feed(2);
    bytes += gen.cut();

    await PrintBluetoothThermal.writeBytes(bytes);
  }

  /// Cetak teks ujian — untuk sahkan sambungan sebelum guna sebenar.
  static Future<void> cetakUjian({
    String namaKedai = 'KEDAI MINUMAN',
    int saizKertas = 58,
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
    bytes += gen.text('Sambungan berjaya / Connection OK',
        styles: const PosStyles(align: PosAlign.center));
    bytes += gen.feed(2);
    bytes += gen.cut();
    await PrintBluetoothThermal.writeBytes(bytes);
  }
}
