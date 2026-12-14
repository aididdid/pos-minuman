// Ujian untuk POS Minuman.
//
// Nota: ujian widget penuh TIDAK boleh dijalankan di sini kerana app ini
// bergantung pada SQLite (`sqflite`) yang hanya wujud pada peranti Android.
// Ujian di bawah menguji logik tulen yang tidak memerlukan pangkalan data.

import 'package:flutter_test/flutter_test.dart';
import 'package:pos_minuman/data/teks.dart';

void main() {
  group('Bahasa (T) — dwibahasa', () {
    test('lalai ialah Bahasa Melayu', () {
      expect(T.bahasa, Bahasa.ms);
    });

    test('bertukar ke English mengubah teks', () {
      T.tetapkan(Bahasa.ms);
      final ms = T.selesai;

      T.tetapkan(Bahasa.en);
      final en = T.selesai;

      expect(en, isNot(equals(ms)),
          reason: 'Teks English patut berbeza daripada Bahasa Melayu');
      expect(en, isNotEmpty);
    });

    test('bertukar balik ke Melayu memulihkan teks asal', () {
      T.tetapkan(Bahasa.ms);
      final asal = T.selesai;

      T.tetapkan(Bahasa.en);
      T.tetapkan(Bahasa.ms);

      expect(T.selesai, equals(asal));
    });

    test('pemberitahu melaporkan perubahan bahasa', () {
      T.tetapkan(Bahasa.ms);
      expect(T.pemberitahu.value, Bahasa.ms);

      T.tetapkan(Bahasa.en);
      expect(T.pemberitahu.value, Bahasa.en,
          reason: 'Skrin melanggan pemberitahu ini untuk dibina semula');
    });

    test('semua teks teras wujud dalam kedua-dua bahasa', () {
      for (final b in [Bahasa.ms, Bahasa.en]) {
        T.tetapkan(b);
        expect(T.selesai, isNotEmpty, reason: 'selesai kosong dalam $b');
        expect(T.cetak, isNotEmpty, reason: 'cetak kosong dalam $b');
        expect(T.batal, isNotEmpty, reason: 'batal kosong dalam $b');
        expect(T.jumlah, isNotEmpty, reason: 'jumlah kosong dalam $b');
      }
    });
  });
}
