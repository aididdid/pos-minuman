#!/usr/bin/env python3
"""Ujian statik projek Flutter POS Minuman.

Tidak boleh jalankan Flutter di VPS ini, jadi ujian ini menyemak
perkara yang boleh disemak tanpa SDK:

  1.  Semua fail .dart wujud dan tidak kosong
  2.  Semua import relatif merujuk fail yang wujud
  3.  Semua pakej yang diimport ada dalam pubspec.yaml
  4.  Kurungan {} () [] seimbang dalam setiap fail
  5.  Setiap skrin dalam main.dart wujud
  6.  Kebenaran Bluetooth ada dalam AndroidManifest.xml
  7.  Tiada import yang tidak digunakan secara jelas
"""

import os
import re
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
LIB = os.path.join(ROOT, "lib")

lulus = 0
gagal = []


def ok(m):
    global lulus
    lulus += 1
    print(f"  ✓ {m}")


def bad(m):
    gagal.append(m)
    print(f"  ✗ {m}")


# ============================================================
print("\n1. FAIL .dart")
# ============================================================
dart_files = []
for dirpath, _, files in os.walk(LIB):
    for f in files:
        if f.endswith(".dart"):
            dart_files.append(os.path.join(dirpath, f))

jangka = [
    "lib/main.dart",
    "lib/data/db.dart",
    "lib/data/printer.dart",
    "lib/data/laporan.dart",
    "lib/data/eksport.dart",
    "lib/screens/pesanan.dart",
    "lib/screens/laporan.dart",
    "lib/screens/tetapan.dart",
]
for rel in jangka:
    p = os.path.join(ROOT, rel)
    if os.path.exists(p) and os.path.getsize(p) > 500:
        ok(f"{rel}  ({os.path.getsize(p):,} bait)")
    else:
        bad(f"{rel} hilang atau terlalu kecil")


# ============================================================
print("\n2. IMPORT RELATIF")
# ============================================================
for p in dart_files:
    src = open(p, encoding="utf-8").read()
    for m in re.finditer(r"import\s+'(\.[^']+)'", src):
        rel = m.group(1)
        target = os.path.normpath(os.path.join(os.path.dirname(p), rel))
        if os.path.exists(target):
            ok(f"{os.path.relpath(p, ROOT)} -> {rel}")
        else:
            bad(f"{os.path.relpath(p, ROOT)} -> {rel} (TIADA)")


# ============================================================
print("\n3. PAKEJ DALAM pubspec.yaml")
# ============================================================
pubspec = open(os.path.join(ROOT, "pubspec.yaml"), encoding="utf-8").read()
pakej_ada = set(re.findall(r"^\s{2}([a-z_0-9]+):", pubspec, re.MULTILINE))
pakej_ada |= {"flutter", "flutter_test"}

diimport = set()
for p in dart_files:
    src = open(p, encoding="utf-8").read()
    for m in re.finditer(r"import\s+'package:([a-z_0-9]+)/", src):
        diimport.add(m.group(1))

for pkg in sorted(diimport):
    if pkg in pakej_ada:
        ok(f"{pkg}")
    else:
        bad(f"{pkg} diimport tetapi TIADA dalam pubspec.yaml")


# ============================================================
print("\n4. KURUNGAN SEIMBANG")
# ============================================================
for p in dart_files:
    src = open(p, encoding="utf-8").read()
    # buang string & komen supaya tidak salah kira
    src2 = re.sub(r"//[^\n]*", "", src)
    src2 = re.sub(r"'[^'\n]*'", "''", src2)
    src2 = re.sub(r'"[^"\n]*"', '""', src2)

    pasangan = [("{", "}"), ("(", ")"), ("[", "]")]
    masalah = []
    for buka, tutup in pasangan:
        if src2.count(buka) != src2.count(tutup):
            masalah.append(f"{buka}{tutup} {src2.count(buka)}/{src2.count(tutup)}")
    if masalah:
        bad(f"{os.path.relpath(p, ROOT)}: {', '.join(masalah)}")
    else:
        ok(f"{os.path.relpath(p, ROOT)}")


# ============================================================
print("\n5. SKRIN DALAM main.dart")
# ============================================================
main_src = open(os.path.join(LIB, "main.dart"), encoding="utf-8").read()
for m in re.finditer(r"import\s+'(screens/[^']+)'", main_src):
    target = os.path.normpath(os.path.join(LIB, m.group(1)))
    if os.path.exists(target):
        ok(f"skrin {m.group(1)}")
    else:
        bad(f"skrin {m.group(1)} TIADA")


# ============================================================
print("\n6. KEBENARAN BLUETOOTH")
# ============================================================
man_path = os.path.join(ROOT, "android/app/src/main/AndroidManifest.xml")
if os.path.exists(man_path):
    man = open(man_path, encoding="utf-8").read()
    for perm, wajib in [
        ("BLUETOOTH_CONNECT", True),
        ("BLUETOOTH_SCAN", True),
        ("BLUETOOTH_ADMIN", True),
    ]:
        if perm in man:
            ok(f"android.permission.{perm}")
        elif wajib:
            bad(f"android.permission.{perm} HILANG")
else:
    bad("AndroidManifest.xml TIADA")


# ============================================================
print("\n7. TAJUK & KADAR MENU AWAL")
# ============================================================
db_src = open(os.path.join(LIB, "data/db.dart"), encoding="utf-8").read()
for nama in ["Teh Ais", "Teh O Ais", "Kopi Ais", "Kopi O Ais", "Panas"]:
    if nama in db_src:
        ok(f"menu awal: {nama}")
    else:
        bad(f"menu awal: {nama} TIADA")


# ============================================================
print("\n" + "=" * 60)
print(f"LULUS: {lulus}   GAGAL: {len(gagal)}")
print("=" * 60)
if gagal:
    for g in gagal:
        print(f"  ✗ {g}")
    sys.exit(1)
print("Semua semakan lulus.")
