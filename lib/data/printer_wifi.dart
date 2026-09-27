import 'dart:async';
import 'dart:io';

/// Cetak ke printer resit melalui rangkaian (WiFi / LAN).
///
/// Kebanyakan printer resit rangkaian menerima **bait ESC/POS mentah**
/// pada port 9100 — protokol yang dikenali sebagai "raw" atau "JetDirect".
/// Tiada driver, tiada handshake, tiada protokol khas.
///
/// Mod yang disokong:
///
///   WiFi biasa (LAN)   — printer dan peranti pada router yang sama.
///                        Ini yang paling stabil. Guna ini kalau boleh.
///
///   WiFi Direct        — printer jadi hotspot sendiri. Peranti mesti
///                        JOIN rangkaian WiFi printer itu dahulu
///                        (macam join WiFi biasa), kemudian cetak.
///                        IP lalai biasanya 192.168.49.1
///
/// Nota: kita TIDAK guna Android WifiP2pManager. Printer resit WiFi Direct
/// bertindak sebagai access point biasa, jadi Socket TCP sudah cukup.
class PrinterWifi {
  static const int portLalai = 9100;

  /// Uji sambungan tanpa mencetak.
  ///
  /// Pulangkan null kalau berjaya, atau mesej ralat kalau gagal.
  /// Ini cara terpantas untuk tahu sama ada IP betul dan printer hidup.
  static Future<String?> ujiSambungan({
    required String ip,
    int port = portLalai,
    Duration timeout = const Duration(seconds: 5),
  }) async {
    if (ip.trim().isEmpty) return 'IP kosong';

    Socket? soket;
    try {
      soket = await Socket.connect(ip.trim(), port, timeout: timeout);
      return null; // berjaya
    } on SocketException catch (e) {
      final m = e.osError?.message ?? e.message;
      if (m.contains('Connection refused')) {
        return 'Printer menjawab tetapi menolak port $port. '
            'Cuba port 9100 atau 515.';
      }
      if (m.contains('No route to host') || m.contains('Network is unreachable')) {
        return 'Tidak dapat capai $ip. '
            'Pastikan peranti ini sudah JOIN WiFi printer itu.';
      }
      if (m.contains('timed out') || e.message.contains('timed out')) {
        return 'Masa tamat. Printer mungkin mati, atau IP salah.';
      }
      return 'Gagal: $m';
    } on TimeoutException {
      return 'Masa tamat selepas ${timeout.inSeconds}s. '
          'Semak IP dan pastikan printer hidup.';
    } catch (e) {
      return 'Gagal: $e';
    } finally {
      try {
        await soket?.close();
      } catch (_) {}
    }
  }

  /// Hantar bait ESC/POS ke printer.
  ///
  /// Bait yang sama digunakan untuk Bluetooth — hanya pengangkutan
  /// yang berbeza.
  static Future<void> hantar(
    List<int> bytes, {
    required String ip,
    int port = portLalai,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    Socket? soket;
    try {
      soket = await Socket.connect(ip.trim(), port, timeout: timeout);
      soket.add(bytes);
      await soket.flush();
    } finally {
      try {
        await soket?.destroy();
      } catch (_) {}
    }
  }
}
