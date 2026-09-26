# POS Minuman — panduan ringkas

POS untuk kedai minuman kecil (medan selera). Satu tablet Android +
printer resit Bluetooth. Semua data dalam tablet, tiada internet.

---

## Untuk pemilik kedai

### Guna harian

```
1.  Buka aplikasi
2.  Tekan minuman  →  setiap ketukan tambah 1 gelas
3.  Tekan CETAK RESIT  →  resit keluar, jualan disimpan
```

Butang lain:

```
Batal         — kosongkan pesanan semasa (belum cetak)
Cetak Semula  — cetak balik resit terakhir (kalau kertas habis)
```

Angka di penjuru atas kanan = jumlah jualan hari ini.

### Tukar harga

```
Tetapan  →  tekan ikon pensel pada minuman  →  tukar  →  Simpan
```

### Laporan

```
Laporan  →  pilih Harian / Bulanan / Tahunan
         →  Muat Turun PDF   (untuk rekod sendiri)
         →  Eksport CSV      (untuk akauntan)
```

Fail akan keluar melalui menu kongsi Android — boleh hantar ke
WhatsApp, emel, atau simpan ke Google Drive.

### Kalau printer tak cetak

```
1.  Pastikan printer HIDUP dan ada kertas
2.  Settings Android  →  Bluetooth  →  pastikan printer
    sudah PAIRED (bukan sekadar dikesan)
3.  Tutup dan buka semula aplikasi
```

**Penting:** printer mesti di-pair dalam Settings Android dahulu,
bukan dalam aplikasi. Bluetooth Classic perlu pairing di peringkat
sistem operasi.

---

## Untuk pembangun

### Keperluan

```
Flutter SDK 3.x
Android SDK (untuk bina APK)
```

### Bina APK

```bash
flutter pub get
flutter build apk --release
```

APK keluar di:

```
build/app/outputs/flutter-apk/app-release.apk
```

Pindahkan ke tablet dan pasang (perlu benarkan "Install unknown apps").

### Struktur

```
lib/
  main.dart                 navigasi bawah, tema
  data/
    db.dart                 SQLite — menu, jualan, butiran, laporan
    printer.dart            cetak resit ESC/POS Bluetooth
    laporan.dart            jana PDF
    eksport.dart            CSV + kongsi
  screens/
    pesanan.dart            skrin utama — grid menu + cart
    laporan.dart            laporan harian/bulanan/tahunan
    tetapan.dart            urus menu, printer
```

### Skema pangkalan data

```
menu      id, nama, harga, susunan, aktif
jualan    id, no_resit, masa, jumlah, batal
butiran   id, jualan_id, nama, harga, qty, subtotal
```

- `no_resit` mula semula setiap hari (1, 2, 3...)
- Menu **dinyahaktif**, bukan dipadam — supaya jualan lama kekal
  merujuk nama yang betul dalam laporan
- `batal = 1` menandakan resit yang dibatalkan; dikecualikan
  dari semua laporan

### Pakej utama

```
sqflite                     simpanan tempatan
print_bluetooth_thermal     cetak Bluetooth Classic
esc_pos_utils_plus          bina arahan ESC/POS
pdf, printing               jana laporan PDF
share_plus                  kongsi fail
```

---

## Spesifikasi printer yang disyorkan

```
✓  ESC/POS
✓  Bluetooth CLASSIC (SPP/RFCOMM) atau DUAL MODE
✗  BUKAN "BLE only" — ia akan paired tetapi tidak muncul
   dalam aplikasi

58mm  — cukup untuk kedai minuman, murah, kecil
80mm  — lebih mudah dibaca, lebih mahal

Model yang disahkan berfungsi:
  Rongta RP58B 58mm        ~RM170
  Xprinter XP-58IIH        ~RM150-190
  GOOJPRT 58mm             ~RM259
  Rongta RP325 80mm        ~RM209
```

---

## Skop yang TIDAK dibina (sengaja)

```
✗  DuitNow QR / pembayaran
✗  Pengurusan stok bahan
✗  Akaun pengguna / log masuk
✗  Awan / segerak berbilang peranti
✗  e-Invoice LHDN

e-Invoice tidak perlu: LHDN mengecualikan perniagaan
bawah RM3 juta setahun (dinaikkan dari RM1 juta pada
1 September 2026). Kedai kecil di medan selera jatuh
dalam pengecualian ini.
```

---

## Status

```
✓  Skrin pesanan (grid menu, cart, qty)
✓  Nombor resit automatik (set semula harian)
✓  Batal + Cetak Semula
✓  Jumlah jualan hari ini di skrin
✓  Cetak resit ESC/POS Bluetooth
✓  Simpanan SQLite (offline)
✓  Menu boleh edit (tambah/edit/buang)
✓  Laporan harian/bulanan/tahunan
✓  Eksport PDF + CSV

BELUM DIUJI: cetakan Bluetooth sebenar (perlu tablet + printer)
```
