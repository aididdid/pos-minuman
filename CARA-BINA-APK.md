# Cara bina APK melalui GitHub Actions

Awak tidak perlu pasang Flutter, Android Studio, atau Java.
GitHub bina APK di pelayan mereka — percuma.

---

## Sekali sahaja: cipta repo

### Pilihan 1 — dari telefon (paling mudah)

```
1.  Buka github.com dalam pelayar telefon
2.  Log masuk (atau daftar — percuma)
3.  Tekan "+"  →  "New repository"
4.  Nama:  pos-minuman
5.  Private  (supaya orang lain tidak nampak)
6.  JANGAN tanda "Add a README"
7.  Tekan "Create repository"
```

### Pilihan 2 — dari PC

```
1.  Pasang Git for Windows  →  git-scm.com
2.  Buka PowerShell
3.  Ikut langkah di bawah
```

---

## Muat naik fail

### Cara paling mudah — muat naik melalui laman GitHub

```
1.  Buka repo awak
2.  Tekan "uploading an existing file"
3.  Seret SEMUA fail dari folder pos-minuman:
       - pubspec.yaml
       - BACA-DULU.md
       - folder lib/
       - folder android/
       - folder .github/
4.  Tekan "Commit changes"
```

**Nota:** folder `.github` bermula dengan titik — Windows mungkin
sembunyikan ia. Dalam File Explorer, aktifkan
`View > Show > Hidden items`.

Kalau awak tidak nampak folder `.github`, buat begini:

```
1.  Dalam repo, tekan "Add file"  →  "Create new file"
2.  Nama fail:  .github/workflows/bina-apk.yml
    (taip "/" akan cipta folder automatik)
3.  Tampal kandungan fail itu
4.  Commit
```

---

## Bina APK

```
1.  Buka repo
2.  Tekan tab "Actions"
3.  Klik "Bina APK" di kiri
4.  Tekan "Run workflow"  →  "Run workflow"
5.  Tunggu 5-10 minit
```

Tanda hijau ✓ = berjaya. Tanda merah ✗ = gagal.

---

## Muat turun APK

```
1.  Tekan pada binaan yang selesai
2.  Skrol ke bawah ke "Artifacts"
3.  Tekan "pos-minuman-apk"
4.  Fail .zip dimuat turun — ekstrak, dapat .apk
```

```
Kalau awak buka GitHub dari telefon, muat turun itu
boleh terus dipasang pada tablet yang sama.
```

---

## Pasang pada tablet

```
1.  Pindahkan fail .apk ke tablet
    (kabel USB, Google Drive, atau WhatsApp sendiri)
2.  Buka fail itu pada tablet
3.  Android akan tanya benarkan "Install unknown apps"
    →  benarkan untuk aplikasi yang awak guna (Files / Chrome)
4.  Tekan "Install"
```

```
Amaran Play Protect mungkin muncul — tekan "Install anyway".
Ini normal untuk APK yang tidak dari Play Store.
```

---

## Setiap kali awak tukar kod

```
Muat naik fail baharu ke GitHub  →  Actions jalan sendiri  →  APK baharu
```

Tiada langkah tambahan. Itu kelebihan cara ini.

---

## Kalau binaan gagal

```
1.  Tekan pada binaan merah
2.  Tekan langkah yang merah
3.  Salin mesej ralat
4.  Hantar kepada saya
```

Ralat paling biasa:

```
"pub get failed"        — pubspec.yaml ada masalah
"Gradle task failed"    — kebenaran atau versi SDK
"Execution failed"      — biasanya kod Dart ada ralat
```

---

## Kos

```
GitHub Actions percuma untuk repo private:
  2,000 minit sebulan

Satu binaan APK:  ~5-10 minit
Jadi: ~200-400 binaan sebulan — percuma
```

Awak tidak akan cecah had itu.
