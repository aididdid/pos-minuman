import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Pengurusan pangkalan data SQLite — semua data kekal dalam tablet.
/// Tiada awan. Berfungsi tanpa internet.
class Db {
  static Database? _db;

  static Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  static Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'pos_minuman.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (d, v) async {
        // ---- menu ----
        await d.execute('''
          CREATE TABLE menu (
            id      INTEGER PRIMARY KEY AUTOINCREMENT,
            nama    TEXT    NOT NULL,
            harga   REAL    NOT NULL,
            susunan INTEGER NOT NULL DEFAULT 0,
            aktif   INTEGER NOT NULL DEFAULT 1
          )
        ''');

        // ---- jualan (satu baris = satu resit) ----
        await d.execute('''
          CREATE TABLE jualan (
            id         INTEGER PRIMARY KEY AUTOINCREMENT,
            no_resit   INTEGER NOT NULL,
            masa       TEXT    NOT NULL,
            jumlah     REAL    NOT NULL,
            batal      INTEGER NOT NULL DEFAULT 0
          )
        ''');

        // ---- butiran (satu baris = satu item dalam resit) ----
        await d.execute('''
          CREATE TABLE butiran (
            id        INTEGER PRIMARY KEY AUTOINCREMENT,
            jualan_id INTEGER NOT NULL,
            nama      TEXT    NOT NULL,
            harga     REAL    NOT NULL,
            qty       INTEGER NOT NULL,
            subtotal  REAL    NOT NULL,
            FOREIGN KEY (jualan_id) REFERENCES jualan (id) ON DELETE CASCADE
          )
        ''');

        await d.execute('CREATE INDEX idx_jualan_masa ON jualan (masa)');
        await d.execute('CREATE INDEX idx_butiran_jualan ON butiran (jualan_id)');

        // ---- menu awal: 5 air ----
        const menuAwal = [
          ('Teh Ais', 2.00),
          ('Teh O Ais', 1.80),
          ('Kopi Ais', 2.20),
          ('Kopi O Ais', 2.00),
          ('Panas', 1.80),
        ];
        for (var i = 0; i < menuAwal.length; i++) {
          await d.insert('menu', {
            'nama': menuAwal[i].$1,
            'harga': menuAwal[i].$2,
            'susunan': i,
          });
        }
      },
    );
  }

  // ============================================================
  // MENU
  // ============================================================

  static Future<List<Map<String, Object?>>> senaraiMenu() async {
    final d = await db;
    return d.query('menu', where: 'aktif = 1', orderBy: 'susunan, id');
  }

  static Future<int> tambahMenu(String nama, double harga) async {
    final d = await db;
    final max = await d.rawQuery('SELECT MAX(susunan) AS m FROM menu');
    final susunan = ((max.first['m'] as int?) ?? 0) + 1;
    return d.insert('menu', {'nama': nama, 'harga': harga, 'susunan': susunan});
  }

  static Future<void> kemasMenu(int id, String nama, double harga) async {
    final d = await db;
    await d.update('menu', {'nama': nama, 'harga': harga},
        where: 'id = ?', whereArgs: [id]);
  }

  /// Nyahaktif — bukan padam, supaya jualan lama kekal merujuk nama lama.
  static Future<void> buangMenu(int id) async {
    final d = await db;
    await d.update('menu', {'aktif': 0}, where: 'id = ?', whereArgs: [id]);
  }

  // ============================================================
  // JUALAN
  // ============================================================

  /// Nombor resit seterusnya. Mula semula setiap hari.
  static Future<int> noResitSeterusnya() async {
    final d = await db;
    final hari = _tarikhHari();
    final r = await d.rawQuery(
      'SELECT MAX(no_resit) AS m FROM jualan WHERE substr(masa, 1, 10) = ?',
      [hari],
    );
    return ((r.first['m'] as int?) ?? 0) + 1;
  }

  /// Simpan satu resit. Pulangkan id jualan.
  static Future<int> simpanJualan({
    required int noResit,
    required List<Map<String, dynamic>> items,
  }) async {
    final d = await db;
    final jumlah = items.fold<double>(
        0, (s, it) => s + (it['harga'] as double) * (it['qty'] as int));

    return d.transaction<int>((txn) async {
      final jualanId = await txn.insert('jualan', {
        'no_resit': noResit,
        'masa': DateTime.now().toIso8601String(),
        'jumlah': jumlah,
      });

      for (final it in items) {
        await txn.insert('butiran', {
          'jualan_id': jualanId,
          'nama': it['nama'],
          'harga': it['harga'],
          'qty': it['qty'],
          'subtotal': (it['harga'] as double) * (it['qty'] as int),
        });
      }
      return jualanId;
    });
  }

  static Future<void> tandakanBatal(int jualanId) async {
    final d = await db;
    await d.update('jualan', {'batal': 1},
        where: 'id = ?', whereArgs: [jualanId]);
  }

  /// Resit terakhir — untuk "Cetak Semula".
  static Future<Map<String, Object?>?> resitTerakhir() async {
    final d = await db;
    final r = await d.query('jualan',
        where: 'batal = 0', orderBy: 'id DESC', limit: 1);
    if (r.isEmpty) return null;

    final j = r.first;
    final butiran = await d.query('butiran',
        where: 'jualan_id = ?', whereArgs: [j['id']], orderBy: 'id');
    return {'jualan': j, 'butiran': butiran};
  }

  // ============================================================
  // LAPORAN
  // ============================================================

  /// Jumlah jualan hari ini (untuk paparan sudut skrin).
  static Future<Map<String, double>> jumlahHariIni() async {
    final d = await db;
    final hari = _tarikhHari();
    final r = await d.rawQuery(
      'SELECT COUNT(*) AS bil, COALESCE(SUM(jumlah), 0) AS jumlah '
      'FROM jualan WHERE batal = 0 AND substr(masa, 1, 10) = ?',
      [hari],
    );
    return {
      'bil': (r.first['bil'] as int).toDouble(),
      'jumlah': (r.first['jumlah'] as num).toDouble(),
    };
  }

  /// Ringkasan ikut julat tarikh (YYYY-MM-DD).
  static Future<Map<String, double>> ringkasan(String dari, String sampai) async {
    final d = await db;
    final r = await d.rawQuery(
      'SELECT COUNT(*) AS bil, COALESCE(SUM(jumlah), 0) AS jumlah '
      'FROM jualan WHERE batal = 0 AND substr(masa, 1, 10) BETWEEN ? AND ?',
      [dari, sampai],
    );
    return {
      'bil': (r.first['bil'] as int).toDouble(),
      'jumlah': (r.first['jumlah'] as num).toDouble(),
    };
  }

  /// Item paling laku dalam julat tarikh.
  static Future<List<Map<String, Object?>>> itemLaku(
      String dari, String sampai) async {
    final d = await db;
    return d.rawQuery(
      'SELECT b.nama, SUM(b.qty) AS qty, SUM(b.subtotal) AS jumlah '
      'FROM butiran b JOIN jualan j ON j.id = b.jualan_id '
      'WHERE j.batal = 0 AND substr(j.masa, 1, 10) BETWEEN ? AND ? '
      'GROUP BY b.nama ORDER BY qty DESC',
      [dari, sampai],
    );
  }

  /// Jualan harian dalam julat (untuk laporan bulanan/tahunan).
  static Future<List<Map<String, Object?>>> jualanHarian(
      String dari, String sampai) async {
    final d = await db;
    return d.rawQuery(
      'SELECT substr(masa, 1, 10) AS tarikh, COUNT(*) AS bil, '
      'SUM(jumlah) AS jumlah FROM jualan '
      'WHERE batal = 0 AND substr(masa, 1, 10) BETWEEN ? AND ? '
      'GROUP BY tarikh ORDER BY tarikh',
      [dari, sampai],
    );
  }

  /// Semua baris butiran dalam julat — untuk eksport CSV.
  static Future<List<Map<String, Object?>>> eksportBaris(
      String dari, String sampai) async {
    final d = await db;
    return d.rawQuery(
      'SELECT j.masa, j.no_resit, j.jumlah AS jumlah_resit, '
      'b.nama, b.harga, b.qty, b.subtotal '
      'FROM jualan j JOIN butiran b ON b.jualan_id = j.id '
      'WHERE j.batal = 0 AND substr(j.masa, 1, 10) BETWEEN ? AND ? '
      'ORDER BY j.masa, j.no_resit',
      [dari, sampai],
    );
  }

  static String _tarikhHari() =>
      DateTime.now().toIso8601String().substring(0, 10);
}
