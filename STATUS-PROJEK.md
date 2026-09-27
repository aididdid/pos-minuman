# POS Minuman — status projek

**Dikemas kini:** 27 September 2026

---

## Apa ini

Aplikasi POS untuk kedai minuman kecil (medan selera).
Dibina untuk kawan Aidid. **Pelanggan pertama, RM200.**

```
Repositori :  github.com/aididdid/pos-minuman   (private)
Kod VPS    :  /home/ubuntu/pos-minuman
Peranti    :  tablet Android + printer resit Bluetooth
```

---

## Keputusan reka bentuk (dan sebabnya)

| Keputusan | Sebab |
|---|---|
| **Native Android (Flutter), bukan PWA** | Web Bluetooth hanya sokong BLE; printer resit guna Bluetooth Classic. Aplikasi web TIDAK boleh cetak. |
| **SQLite tempatan, bukan awan** | Medan selera — internet mungkin lemah. Awan = tak boleh jual bila internet putus. |
| **Tiada log masuk, tiada sync** | Satu kedai, satu kaunter. Dua peranti berasingan = buku berasingan. |
| **Cetak TIDAK wajib** | Kalau printer rosak, kedai mesti terus berniaga. Pesanan disimpan dahulu, cetak kemudian. |
| **Resit boleh dilihat di skrin** | Pelanggan ambil gambar sebagai bukti kalau resit fizikal tiada. |
| **Skema DB berversi (v1→v4)** | Migrasi automatik; data lama kekal bila aplikasi dikemas kini. |
| **Nama kedai boleh diubah dalam app** | Satu APK untuk SEMUA kedai. Tidak perlu bina semula untuk setiap pelanggan. |

---

## Ciri yang siap

```
✓  Skrin pesanan — grid menu, satu ketukan = satu gelas
✓  Cart dengan +/− dan jumlah masa nyata
✓  Butang Batal + Cetak Semula
✓  Nombor resit automatik (set semula setiap hari)
✓  Jumlah jualan hari ini di bar atas
✓  Cetak resit ESC/POS Bluetooth
✓  Resit di skrin (untuk pelanggan ambil gambar)
✓  Sejarah pesanan — cari ikut no. resit atau tarikh
✓  Simpanan SQLite (offline penuh)
✓  Laporan harian / bulanan / tahunan
✓  Eksport PDF + CSV (kongsi melalui WhatsApp/emel)
✓  Menu boleh edit (tambah/edit/buang, had harga RM1,000)
✓  Tetapan 4 halaman: Nama Kedai, Printer, Menu, Bahasa
✓  Dwibahasa penuh — Bahasa Melayu / English
✓  Susun atur berasingan untuk telefon dan tablet
```

---

## Struktur kod

```
lib/
  main.dart                    navigasi + bahasa
  data/
    db.dart                    SQLite, 4 versi skema
    printer.dart               cetak ESC/POS Bluetooth
    laporan.dart               jana PDF
    eksport.dart               CSV + kongsi
    teks.dart                  SEMUA teks dwibahasa
  screens/
    pesanan.dart               skrin utama
    resit.dart                 paparan resit
    sejarah.dart               sejarah pesanan
    laporan.dart               laporan
    tetapan.dart               menu tetapan (4 pilihan)
    tetapan_kedai.dart         nama/alamat/saiz kertas
    tetapan_menu.dart          urus menu
    tetapan_printer.dart       sambung printer
```

---

## Cara bina APK

**GitHub Actions** — VPS tiada Java, tiada Android SDK, RAM hanya ~1 GB.
Bina APK perlukan ~2.8 GB. GitHub runner ada 16 GB dan percuma.

```
Setiap push ke main → binaan automatik → APK dalam Artifacts
```

Muat turun: repo → tab **Actions** → binaan hijau → **Artifacts**

```
APK berasingan ikut seni bina:
  pos-minuman-arm64.apk     17.9 MB   ← cuba ini dahulu
  pos-minuman-arm32.apk     15.6 MB   ← peranti lama
  pos-minuman-x86_64.apk    19.4 MB   ← emulator sahaja
```

---

## Perkara yang BELUM diuji

```
⚠️  Cetakan Bluetooth sebenar — belum pernah dijalankan.
    Tiada tablet dan tiada printer di VPS.
    Jangkakan pelarasan margin/lebar kertas pada percubaan pertama.
```

```
Status Bluetooth perlu disahkan pada peranti sebenar:
  ·  Kebenaran "Nearby devices" mesti diberi dahulu
  ·  Printer mesti di-pair dalam Settings Bluetooth Android
  ·  Kemudian baru muncul dalam senarai aplikasi
```

---

## Pelan masa depan (belum dibina)

```
VERSI SEKARANG  —  basic, offline, satu peranti (percuma)

VERSI PLAY STORE:
  ·  Percuma  — sama seperti sekarang
  ·  Premium  — sync + log masuk Google + fungsi tambahan
  ·  Custom   — borang permintaan fungsi

Nota: kalau premium dalam app yang SAMA, perlu In-App Purchase
      Google Play (komisen 15-30%). Kalau app berasingan,
      tiada komisen tetapi dua app untuk dijaga.
```

```
Cadangan: buktikan versi asas di kedai sebenar dahulu.
Jangan bina sync sebelum ada pelanggan kedua yang memerlukannya.
```

---

## Pelajaran (sudah disimpan dalam skill)

```
skill: flutter-apk-via-github-actions
skill: android-bluetooth-thermal-printing
```

Yang paling penting:

```
1.  Android 12+ melaporkan Bluetooth sebagai MATI kalau
    kebenaran BLUETOOTH_CONNECT belum diberi. Semak kebenaran
    DAHULU, bukan bluetoothEnabled.

2.  Jangan simpan folder android/ dalam repo — jana dengan
    `flutter create --platforms=android` semasa binaan.
    Kalau tidak: "deleted Android v1 embedding".

3.  Jangan pin versi Flutter lama — pakej moden perlukan
    Dart SDK terkini.

4.  Jangan biar printer menghalang jualan. Simpan dahulu,
    cetak kemudian.

5.  Terjemah SEMUA atau tidak langsung. Separuh terjemah
    nampak rosak.
```

---

## Harga

```
Pelanggan pertama :  RM200 (app pertama, belum di Play Store)
```

```
Cadangan untuk pelanggan seterusnya:
  Pemasangan + latihan        RM1,500 - 2,500
  Sokongan bulanan            RM100 - 150/bulan

Nota: RM200 pertama itu bayaran untuk BUKTI, bukan untuk kod.
Dengan tangkapan skrin + testimoni, kedai kedua boleh RM500-800.
```
