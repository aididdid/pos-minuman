import 'package:flutter/foundation.dart';

/// Bahasa antara muka.
enum Bahasa { ms, en }

/// Teks antara muka — dwibahasa (Bahasa Melayu / English).
///
/// Penggunaan:
///   Text(T.selesai)
///   Text(T.namaKedai)
///
/// Tukar bahasa:
///   T.tetapkan(Bahasa.en);   // simpan juga ke pangkalan data
///
/// Semua teks mesti melalui kelas ini supaya satu penukaran bahasa
/// menukar seluruh aplikasi.
class T {
  T._();

  static Bahasa _b = Bahasa.ms;

  /// Pemberitahu perubahan bahasa — skrin melanggan ini supaya
  /// ia dibina semula apabila bahasa ditukar.
  static final ValueNotifier<Bahasa> pemberitahu =
      ValueNotifier<Bahasa>(Bahasa.ms);

  static Bahasa get bahasa => _b;

  static void tetapkan(Bahasa b) {
    _b = b;
    pemberitahu.value = b;
  }

  static bool get en => _b == Bahasa.en;

  static String _p(String ms, String en_) => en ? en_ : ms;

  // ============================================================
  // AM
  // ============================================================
  static String get selesai => _p('Selesai', 'Done');
  static String get simpan => _p('Simpan', 'Save');
  static String get batal => _p('Batal', 'Cancel');
  static String get tambah => _p('Tambah', 'Add');
  static String get ubah => _p('Ubah', 'Edit');
  static String get buang => _p('Buang', 'Remove');
  static String get cari => _p('Cari', 'Search');
  static String get refresh => _p('Muat semula', 'Refresh');
  static String get disimpan => _p('Disimpan', 'Saved');
  static String get ya => _p('Ya', 'Yes');
  static String get pilihan => _p('Pilihan', 'Optional');
  static String get tiada => _p('Tiada', 'None');

  // ============================================================
  // NAVIGASI
  // ============================================================
  static String get pesanan => _p('Pesanan', 'Orders');
  static String get laporan => _p('Laporan', 'Reports');
  static String get tetapan => _p('Tetapan', 'Settings');

  // ============================================================
  // SKRIN PESANAN
  // ============================================================
  static String get pesananSemasa => _p('Pesanan Semasa', 'Current Order');
  static String get tekanMenu => _p('Tekan menu untuk mula', 'Tap a menu item to start');
  static String get jumlah => _p('JUMLAH', 'TOTAL');
  static String get item => _p('item', 'items');
  static String get cetakResit => _p('CETAK RESIT', 'PRINT RECEIPT');
  static String get simpanPesanan => _p('SIMPAN PESANAN', 'SAVE ORDER');
  static String get cetak => _p('Cetak', 'Print');
  static String get simpanPendek => _p('SIMPAN', 'SAVE');
  static String get selesaiHuruf => _p('SELESAI', 'DONE');
  static String get cetakSemula => _p('Cetak Semula', 'Reprint');
  static String get sejarah => _p('Sejarah pesanan', 'Order history');
  static String get resit => _p('Resit', 'Receipt');
  static String get hariIni => _p('Hari ini', 'Today');
  static String get resitKecil => _p('resit', 'receipts');
  static String get belumCetak => _p('belum cetak', 'not printed');
  static String get printerTiadaResitSkrin =>
      _p('Printer tiada — resit akan dipapar di skrin',
         'No printer — receipt will be shown on screen');
  static String get tiadaItem => _p('Tiada item dalam pesanan', 'No items in order');
  static String get pesananDibatalkan => _p('Pesanan dibatalkan', 'Order cancelled');
  static String get tiadaMenuTambah =>
      _p('Tiada menu. Tambah dalam Tetapan.', 'No menu. Add in Settings.');
  static String get resitDicatat => _p('Resit dicatat', 'Receipt recorded');
  static String get cetakGagalDisimpan =>
      _p('Cetak gagal, pesanan tetap disimpan',
         'Print failed, order saved anyway');
  static String get printerTidakSambung =>
      _p('Printer tidak disambung. Pesanan tetap disimpan.',
         'Printer not connected. Order saved anyway.');

  // ============================================================
  // SKRIN RESIT
  // ============================================================
  static String get belumDicetakNota =>
      _p('Resit ini belum dicetak. Pelanggan boleh ambil gambar skrin ini '
         'sebagai bukti pembelian.',
         'This receipt has not been printed. The customer may photograph '
         'this screen as proof of purchase.');
  static String get sudahDicetak => _p('Resit sudah dicetak', 'Receipt printed');
  static String get tarikh => _p('Tarikh', 'Date');
  static String get masa => _p('Masa', 'Time');
  static String get noResit => _p('No. Resit', 'Receipt No.');
  static String get terimaKasih => _p('Terima kasih', 'Thank you');
  static String get datangLagi => _p('Silalah datang lagi', 'Please come again');
  static String get resitTidakDicetak => _p('Resit tidak dicetak', 'Receipt not printed');
  static String get cetakSekaliLagi => _p('Cetak sekali lagi', 'Print again');
  static String get printerBelumSambungPair =>
      _p('Printer belum disambung. Pair dalam Settings Bluetooth.',
         'Printer not connected. Pair it in Bluetooth settings.');

  // ============================================================
  // SEJARAH
  // ============================================================
  static String get sejarahPesanan => _p('Sejarah Pesanan', 'Order History');
  static String get cariResitAtauTarikh =>
      _p('Cari no. resit atau tarikh (2026-09-27)',
         'Search receipt no. or date (2026-09-27)');
  static String get tiadaPesanan => _p('Tiada pesanan lagi', 'No orders yet');
  static String get tiadaSepadan => _p('Tiada pesanan sepadan', 'No matching orders');

  // ============================================================
  // LAPORAN
  // ============================================================
  static String get harian => _p('Harian', 'Daily');
  static String get bulanan => _p('Bulanan', 'Monthly');
  static String get tahunan => _p('Tahunan', 'Yearly');
  static String get muatTurunPdf => _p('Muat Turun PDF', 'Download PDF');
  static String get eksportCsv => _p('Eksport CSV', 'Export CSV');
  static String get jumlahResit => _p('Resit', 'Receipts');
  static String get jumlahJualan => _p('Jualan', 'Sales');
  static String get purata => _p('Purata', 'Average');
  static String get tiadaJualanTempoh =>
      _p('Tiada jualan untuk tempoh ini', 'No sales for this period');
  static String get gelas => _p('gelas', 'cups');
  static String get jualanIkutItem => _p('Jualan Ikut Item', 'Sales by Item');
  static String get pecahanHarian => _p('Pecahan Harian', 'Daily Breakdown');
  static String get laporanHarian => _p('Laporan Harian', 'Daily Report');
  static String get laporanBulanan => _p('Laporan Bulanan', 'Monthly Report');
  static String get laporanTahunan => _p('Laporan Tahunan', 'Yearly Report');
  static String get dijanaPada => _p('Dijana pada', 'Generated on');
  static String get hingga => _p('hingga', 'to');

  // ============================================================
  // TETAPAN
  // ============================================================
  static String get namaKedai => _p('Nama Kedai', 'Shop Name');
  static String get printer => _p('Printer', 'Printer');
  static String get menu => _p('Menu', 'Menu');
  static String get labelBahasa => _p('Bahasa', 'Language');
  static String get namaKedaiKosong =>
      _p('Nama kedai tidak boleh kosong', 'Shop name cannot be empty');
  static String get contohNamaKedai =>
      _p('Contoh: Kedai Minuman Pak Ali', 'e.g. Ali\'s Drink Stall');
  static String get barisAlamat => _p('Baris alamat', 'Address line');
  static String get contohAlamat =>
      _p('Contoh: Medan Selera Seksyen 7', 'e.g. Section 7 Food Court');
  static String get barisBawahResit => _p('Baris bawah resit', 'Receipt footer line');
  static String get saizKertas => _p('Saiz kertas', 'Paper size');
  static String get notaSaizKertas =>
      _p('Kebanyakan printer kecil guna 58 mm.',
         'Most small printers use 58 mm.');
  static String get namaIniMuncul =>
      _p('Nama ini muncul pada resit dan laporan.',
         'This name appears on receipts and reports.');
  static String get dataDalamPeranti =>
      _p('Data disimpan dalam peranti ini sahaja.',
         'Data is stored on this device only.');

  // ---- printer ----
  static String get tersambung => _p('Tersambung', 'Connected');
  static String get belumTersambung => _p('Belum tersambung', 'Not connected');
  static String get sediaCetakResit =>
      _p('Sedia untuk cetak resit', 'Ready to print receipts');
  static String get pilihPrinterBawah =>
      _p('Pilih printer di bawah', 'Choose a printer below');
  static String get perluKebenaran => _p('Perlu kebenaran', 'Permission needed');
  static String get bluetoothMati => _p('Bluetooth mati', 'Bluetooth is off');
  static String get belumSambung => _p('Belum sambung', 'Not connected');
  static String get kebenaranDiperlukan =>
      _p('Kebenaran Bluetooth diperlukan', 'Bluetooth permission needed');
  static String get arahanKebenaran =>
      _p('Tekan butang refresh di atas. Android akan tanya kebenaran '
         '"Nearby devices" — pilih Benarkan.',
         'Tap refresh above. Android will ask for "Nearby devices" '
         'permission — choose Allow.');
  static String get arahanBluetoothMati =>
      _p('Hidupkan Bluetooth pada peranti ini, kemudian tekan refresh.',
         'Turn on Bluetooth on this device, then tap refresh.');
  static String get tiadaPerantiPair =>
      _p('Tiada peranti di-pair', 'No paired devices');
  static String get arahanPair =>
      _p('Buka Settings Bluetooth Android, pair printer dahulu, '
         'kemudian tekan refresh di atas.',
         'Open Android Bluetooth settings, pair the printer first, '
         'then tap refresh above.');
  static String get cariPeranti => _p('Cari peranti...', 'Search devices...');
  static String get tiadaPerantiSepadan =>
      _p('Tiada peranti sepadan carian', 'No matching devices');
  static String get cetakUjian => _p('Cetak Ujian', 'Test Print');
  static String get putus => _p('Putus', 'Disconnect');
  static String get aktif => _p('Aktif', 'Active');
  static String get tiadaNama => _p('(tiada nama)', '(no name)');

  // ---- menu ----
  static String get tambahMenu => _p('Tambah Menu', 'Add Menu');
  static String get editMenu => _p('Edit Menu', 'Edit Menu');
  static String get namaMinuman => _p('Nama minuman', 'Drink name');
  static String get harga => _p('Harga (RM)', 'Price (RM)');
  static String get contohHarga => _p('Contoh: 2.00 atau 2.50', 'e.g. 2.00 or 2.50');
  static String get cariMenu => _p('Cari menu...', 'Search menu...');
  static String get tiadaMenuTambahTekan =>
      _p('Tiada menu. Tekan Tambah.', 'No menu. Tap Add.');
  static String get tiadaMenuSepadan =>
      _p('Tiada menu sepadan dengan carian.', 'No matching menu items.');
  static String get namaMestiDiisi => _p('Nama minuman mesti diisi', 'Drink name is required');
  static String get hargaTidakSah =>
      _p('Harga tidak sah. Contoh: 2.00', 'Invalid price. e.g. 2.00');
  static String get hargaMelebihi =>
      _p('Harga melebihi RM1,000 — semak semula',
         'Price above RM1,000 — please check');
  static String get buangMenu => _p('Buang menu?', 'Remove menu item?');
  static String get buangMenuNota =>
      _p('tidak lagi muncul di skrin pesanan.\n\nJualan lama kekal dalam laporan.',
         'will no longer appear on the order screen.\n\nPast sales remain in reports.');

  // ---- bahasa ----
  static String get tukarBahasa => _p('Tukar Bahasa', 'Change Language');
  static String get bahasaMelayu => _p('Bahasa Melayu', 'Malay');
  static String get bahasaInggeris => _p('English', 'English');


  // ---- mesej ralat am ----
  static String get gagal => _p('Gagal', 'Failed');
  static String get gagalJanaPdf => _p('Gagal jana PDF', 'Failed to generate PDF');
  static String get gagalEksportCsv => _p('Gagal eksport CSV', 'Failed to export CSV');

  // ---- mesej printer ----
  static String get gagalSambung => _p('Gagal sambung printer', 'Failed to connect');
  static String get diputuskan => _p('Printer diputuskan', 'Printer disconnected');
  static String get ujianDihantar => _p('Ujian dihantar ke printer', 'Test sent to printer');
  static String get gagalCetakUjian => _p('Gagal cetak ujian', 'Test print failed');
  static String get perantiDisembunyikan =>
      _p('peranti lain disembunyikan — taip nama untuk cari.',
         'other devices hidden — type a name to search.');

  // ---- jenis sambungan ----
  static String get jenisSambungan => _p('Jenis sambungan', 'Connection type');
  static String get alamatIpPrinter => _p('Alamat IP printer', 'Printer IP address');
  static String get ujiSambungan => _p('Uji Sambungan', 'Test Connection');
  static String get caraSambungWifi => _p('Cara sambung printer WiFi', 'How to connect a WiFi printer');
  static String get langkahWifi => _p(
      '1.  Hidupkan printer dan tunggu ia bersedia.\n'
      '2.  Pada peranti ini: Settings > WiFi. Sambung ke rangkaian '
      'printer itu (nama biasanya seperti "POS-xxxx" atau "Printer_xxxx").\n'
      '3.  Cari alamat IP printer — biasanya tercetak pada kertas ujian '
      'printer, atau 192.168.49.1 untuk WiFi Direct.\n'
      '4.  Taip IP itu di atas dan tekan Uji Sambungan.\n\n'
      'Nota: untuk WiFi biasa (LAN), printer dan peranti ini mesti '
      'pada rangkaian yang sama.',
      '1.  Turn the printer on and wait for it to be ready.\n'
      '2.  On this device: Settings > WiFi. Join the printer\'s network '
      '(its name usually looks like "POS-xxxx" or "Printer_xxxx").\n'
      '3.  Find the printer IP — it is usually printed on the printer\'s '
      'test page, or 192.168.49.1 for WiFi Direct.\n'
      '4.  Type that IP above and tap Test Connection.\n\n'
      'Note: for a normal WiFi (LAN) printer, the printer and this '
      'device must be on the same network.');
  static String get gagalCetak => _p('Cetak gagal', 'Print failed');
  static String get resitDicetak => _p('Resit dicetak', 'Receipt printed');
  static String get tiadaResitCetakSemula =>
      _p('Tiada resit untuk dicetak semula', 'No receipt to reprint');
  static String get resitDicetakSemula => _p('Resit dicetak semula', 'Receipt reprinted');
  static String get sedangsambung => _p('Sedang disambung...', 'Connecting...');
}
