# POS Minuman

A point-of-sale app for a small Malaysian drinks stall (*medan selera*). One Android tablet, one Bluetooth receipt printer, no internet connection required.

Built as a paid client project for a drinks stall. Features are complete; hardware testing on the stall's own tablet and printer is the remaining step.

---

## What it does

A stall worker taps a drink on a grid, taps **CETAK RESIT**, and a receipt prints. That's the whole workflow. Everything else is built around making that loop reliable.

| Feature | Notes |
|---|---|
| Order screen | Menu grid, one tap = one cup, running total |
| Receipt printing | ESC/POS over Bluetooth Classic, 58 mm thermal |
| On-screen receipt | Customers photograph it as proof when paper runs out |
| Order history | Search by receipt number or date, reprint any past receipt |
| Reports | Daily, monthly, yearly totals |
| Export | PDF and CSV, shared via WhatsApp or email |
| Editable menu | Add, edit, deactivate items; price capped at RM 1,000 |
| Bilingual | Full Bahasa Malaysia / English, switchable in-app |
| Separate layouts | Phone and tablet |

---

## Technical decisions

The interesting part of this project is what was deliberately left out.

**Native Flutter, not a PWA.** Web Bluetooth only supports BLE. Receipt printers use Bluetooth Classic. A web app physically cannot print to them — so the "simpler" choice would have removed the core feature.

**Local SQLite, not a cloud backend.** A *medan selera* has unreliable wifi. If the app needed a server, the stall could not sell when the connection dropped. All data lives on the device.

**No login, no sync.** One stall, one counter. Two devices would mean two separate books, which is worse than one accurate one.

**Printing is not mandatory.** If the printer dies mid-service, the stall must keep trading. Orders are saved first and printed after — the receipt can be reprinted from history once the printer is back.

**Versioned schema (v1 → v4).** Migrations run automatically on upgrade so existing sales data survives app updates.

**One APK for every stall.** The shop name, address and receipt footer are settings, not build constants — so a second customer does not need a rebuild.

**All-or-nothing translation.** Every user-facing string lives in `lib/data/teks.dart`. A half-translated interface looks broken, so the rule was: translate all of it or none of it.

---

## Structure

```
lib/
  main.dart                    navigation + language state
  data/
    db.dart                    SQLite, 4 schema versions
    printer.dart               ESC/POS Bluetooth printing
    printer_wifi.dart          TCP 9100 fallback
    laporan.dart               PDF report generation
    eksport.dart               CSV export + share sheet
    teks.dart                  every bilingual string
  screens/
    pesanan.dart               order screen
    resit.dart                 receipt view
    sejarah.dart               order history
    laporan.dart               reports
    tetapan*.dart              settings (shop, printer, menu, language)
```

---

## Building

Requires Flutter 3.x and Java 17.

```bash
flutter pub get
flutter build apk --release --split-per-abi
```

CI builds a release APK on every push to `main` via GitHub Actions — see `.github/workflows/bina-apk.yml`.

---

## Hardware

Tested with 58 mm Bluetooth thermal printers (Rongta RP58B, Xprinter XP-58IIH). 80 mm printers work over the WiFi/TCP path.

---

## Status

All features listed above are implemented and the app builds. Bluetooth receipt printing has **not yet been verified on the stall's physical tablet and printer** — that is the next step, and paper-width/margin adjustments are expected on first run. Details in `STATUS-PROJEK.md`.

---

## License

Source published for reference and portfolio purposes. See `LICENSE`.
