import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Pengurusan pangkalan data SQLite — semua data kekal dalam tablet.
/// Tiada awan. Berfungsi tanpa internet.
class Db {
  static Database? _db;

  /// Versi skema. Naikkan bila tambah lajur/jadual.
  ///   v1 — menu, jualan, butiran
  ///   v2 — tambah jualan.dicetak (tanda resit fizikal sudah keluar)
  ///   v3 — tambah jadual tetapan (nama kedai, alamat)
  ///   v4 — tambah tetapan.bahasa
  ///   v5 — tambah tetapan jenis_printer/ip_printer/port_printer
  static const int versi = 5;

  static Future<Database> get db async {
    _db ??= await _open();
    return _db!;
  }

  static Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'pos_minuman.db');

    return openDatabase(
      path,
      version: versi,
      onCreate: (d, v) async {
        await _ciptaJadual(d);
        await _ciptaJadualTetapan(d);
        await _isiTetapanAwal(d);
        await _isiMenuAwal(d);
      },
      onUpgrade: (d, dari, ke) async {
        if (dari < 2) {
          // Transaksi lama dianggap sudah dicetak — ia direkod sebelum
          // lajur ini wujud, dan pada masa itu cetak adalah wajib.
          await d.execute(
              'ALTER TABLE jualan ADD COLUMN dicetak INTEGER NOT NULL DEFAULT 1');
        }
        if (dari < 3) {
          await _ciptaJadualTetapan(d);
          await _isiTetapanAwal(d);
        }
        if (dari < 4) {
          await d.execute(
              "ALTER TABLE tetapan ADD COLUMN bahasa TEXT NOT NULL DEFAULT 'ms'");
        }
        if (dari < 5) {
          await d.execute(
              "ALTER TABLE tetapan ADD COLUMN jenis_printer TEXT NOT NULL DEFAULT 'bluetooth'");
          await d.execute(
              "ALTER TABLE tetapan ADD COLUMN ip_printer TEXT NOT NULL DEFAULT ''");
          await d.execute(
              'ALTER TABLE tetapan ADD COLUMN port_printer INTEGER NOT NULL DEFAULT 9100');
        }
      },
    );
  }

  /// Jadual tetapan — satu baris sahaja (id = 1).
  ///
  /// [jenis_printer] — 'bluetooth' atau 'wifi'
  static Future<void> _ciptaJadualTetapan(Database d) async {
    await d.execute('''
      CREATE TABLE tetapan (
        id           INTEGER PRIMARY KEY,
        nama_kedai   TEXT NOT NULL DEFAULT 'KEDAI MINUMAN',
        baris_alamat TEXT NOT NULL DEFAULT '',
        kaki_resit   TEXT NOT NULL DEFAULT 'Terima kasih',
        saiz_kertas  INTEGER NOT NULL DEFAULT 58,
        bahasa       TEXT NOT NULL DEFAULT 'ms',
        jenis_printer TEXT NOT NULL DEFAULT 'bluetooth',
        ip_printer   TEXT NOT NULL DEFAULT '',
        port_printer INTEGER NOT NULL DEFAULT 9100
      )
    ''');
  }

  static Future<void> _isiTetapanAwal(Database d) async {
    await d.insert('tetapan', {'id': 1}, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  static Future<void> _ciptaJadual(Database d) async {
    await d.execute('''
      CREATE TABLE menu (
        id      INTEGER PRIMARY KEY AUTOINCREMENT,
        nama    TEXT    NOT NULL,
        harga   REAL    NOT NULL,
        susunan INTEGER NOT NULL DEFAULT 0,
        aktif   INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await d.execute('''
      CREATE TABLE jualan (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        no_resit   INTEGER NOT NULL,
        masa       TEXT    NOT NULL,
        jumlah     REAL    NOT NULL,
        batal      INTEGER NOT NULL DEFAULT 0,
        dicetak    INTEGER NOT NULL DEFAULT 0
      )
    ''');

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
    await d.execute('CREATE INDEX idx_jualan_dicetak ON jualan (dicetak)');
  }

  static Future<void> _isiMenuAwal(Database d) async {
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
  ///
  /// [dicetak] 1 kalau resit fizikal sudah keluar, 0 kalau belum.
  static Future<int> simpanJualan({
    required int noResit,
    required List<Map<String, dynamic>> items,
    int dicetak = 0,
    DateTime? masa,
  }) async {
    final d = await db;
    final jumlah = items.fold<double>(
        0, (s, it) => s + (it['harga'] as double) * (it['qty'] as int));

    return d.transaction<int>((txn) async {
      final jualanId = await txn.insert('jualan', {
        'no_resit': noResit,
        'masa': (masa ?? DateTime.now()).toIso8601String(),
        'jumlah': jumlah,
        'dicetak': dicetak,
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

  /// Tanda resit sudah dicetak (selepas cetak berjaya).
  static Future<void> tandakanDicetak(int jualanId) async {
    final d = await db;
    await d.update('jualan', {'dicetak': 1},
        where: 'id = ?', whereArgs: [jualanId]);
  }

  /// Resit terakhir — untuk "Cetak Semula".
  static Future<Map<String, Object?>?> resitTerakhir() async {
    final d = await db;
    final r = await d.query('jualan',
        where: 'batal = 0', orderBy: 'id DESC', limit: 1);
    if (r.isEmpty) return null;
    return _resitLengkap(d, r.first);
  }

  /// Resit mengikut id — untuk buka semula paparan resit.
  static Future<Map<String, Object?>?> resitMengikutId(int jualanId) async {
    final d = await db;
    final r = await d
        .query('jualan', where: 'id = ?', whereArgs: [jualanId], limit: 1);
    if (r.isEmpty) return null;
    return _resitLengkap(d, r.first);
  }

  static Future<Map<String, Object?>> _resitLengkap(
      Database d, Map<String, Object?> jualan) async {
    final butiran = await d.query('butiran',
        where: 'jualan_id = ?', whereArgs: [jualan['id']], orderBy: 'id');
    return {'jualan': jualan, 'butiran': butiran};
  }

  /// Resit yang belum dicetak fizikal — untuk cetak kemudian.
  static Future<List<Map<String, Object?>>> resitBelumDicetak() async {
    final d = await db;
    return d.query('jualan',
        where: 'batal = 0 AND dicetak = 0', orderBy: 'id DESC', limit: 50);
  }

  /// Senarai jualan (tanpa butiran) untuk skrin sejarah.
  ///
  /// [carian] — nombor resit atau tarikh (YYYY-MM-DD), pilihan.
  static Future<List<Map<String, Object?>>> senaraiJualan({
    String? carian,
    int had = 200,
  }) async {
    final d = await db;
    if (carian != null && carian.trim().isNotEmpty) {
      final q = carian.trim();
      // buang '#' di hadapan kalau ada
      final bersih = q.startsWith('#') ? q.substring(1) : q;
      return d.query(
        'jualan',
        where: 'batal = 0 AND (CAST(no_resit AS TEXT) LIKE ? '
            'OR substr(masa, 1, 10) LIKE ?)',
        whereArgs: ['%$bersih%', '%$bersih%'],
        orderBy: 'id DESC',
        limit: had,
      );
    }
    return d.query('jualan',
        where: 'batal = 0', orderBy: 'id DESC', limit: had);
  }

  /// Butiran satu jualan — untuk papar semula resit.
  static Future<List<Map<String, Object?>>> butiranJualan(int jualanId) async {
    final d = await db;
    return d.query('butiran',
        where: 'jualan_id = ?', whereArgs: [jualanId], orderBy: 'id');
  }

  static Future<int> bilanganBelumDicetak() async {
    final d = await db;
    final r = await d.rawQuery(
        'SELECT COUNT(*) AS n FROM jualan WHERE batal = 0 AND dicetak = 0');
    return (r.first['n'] as int?) ?? 0;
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

  // ============================================================
  // TETAPAN (nama kedai, alamat, kaki resit)
  // ============================================================

  /// Baca tetapan. Kalau jadual kosong (DB lama), cipta baris lalai.
  static Future<Map<String, Object?>> tetapan() async {
    final d = await db;
    final r = await d.query('tetapan', where: 'id = 1', limit: 1);
    if (r.isEmpty) {
      await _isiTetapanAwal(d);
      final r2 = await d.query('tetapan', where: 'id = 1', limit: 1);
      return r2.first;
    }
    return r.first;
  }

  static Future<void> simpanTetapan({
    required String namaKedai,
    required String barisAlamat,
    required String kakiResit,
    required int saizKertas,
  }) async {
    final d = await db;
    await d.update(
      'tetapan',
      {
        'nama_kedai': namaKedai,
        'baris_alamat': barisAlamat,
        'kaki_resit': kakiResit,
        'saiz_kertas': saizKertas,
      },
      where: 'id = 1',
    );
  }

  /// Simpan pilihan bahasa sahaja.
  static Future<void> simpanBahasa(String kod) async {
    final d = await db;
    await d.update('tetapan', {'bahasa': kod}, where: 'id = 1');
  }

  /// Simpan tetapan printer (jenis, IP, port).
  ///
  /// [jenis] — 'bluetooth' atau 'wifi'
  static Future<void> simpanPrinter({
    required String jenis,
    required String ip,
    required int port,
  }) async {
    final d = await db;
    await d.update(
      'tetapan',
      {'jenis_printer': jenis, 'ip_printer': ip, 'port_printer': port},
      where: 'id = 1',
    );
  }
}
