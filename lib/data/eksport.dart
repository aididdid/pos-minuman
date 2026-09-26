import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'db.dart';

/// Eksport CSV — untuk pelanggan simpan sendiri atau hantar kepada
/// akauntan. Fail disimpan ke folder sementara dan dikongsi
/// melalui menu kongsi Android (WhatsApp, emel, Drive, dan lain-lain).
class Eksport {
  static Future<File> csv(String dari, String sampai) async {
    final baris = await Db.eksportBaris(dari, sampai);

    final buf = StringBuffer();
    buf.writeln('Tarikh,No Resit,Item,Harga,Qty,Subtotal,Jumlah Resit');

    for (final r in baris) {
      buf.writeln([
        r['masa'].toString(),
        r['no_resit'].toString(),
        _petik(r['nama'].toString()),
        (r['harga'] as num).toStringAsFixed(2),
        r['qty'].toString(),
        (r['subtotal'] as num).toStringAsFixed(2),
        (r['jumlah_resit'] as num).toStringAsFixed(2),
      ].join(','));
    }

    final dir = await getTemporaryDirectory();
    final fail = File('${dir.path}/jualan_${dari}_hingga_$sampai.csv');
    await fail.writeAsString(buf.toString(), flush: true);
    return fail;
  }

  /// Kongsi fail melalui menu kongsi Android.
  static Future<void> kongsi(File fail, String tajuk) async {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(fail.path)], subject: tajuk),
    );
  }

  /// Kongsi PDF yang dijana dalam memori.
  static Future<void> kongsiPdf(List<int> bytes, String namaFail) async {
    final dir = await getTemporaryDirectory();
    final fail = File('${dir.path}/$namaFail');
    await fail.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(fail.path)], subject: namaFail),
    );
  }

  /// Bungkus nilai CSV supaya koma dalam nama tidak memecahkan baris.
  static String _petik(String s) =>
      s.contains(',') || s.contains('"') ? '"${s.replaceAll('"', '""')}"' : s;
}
