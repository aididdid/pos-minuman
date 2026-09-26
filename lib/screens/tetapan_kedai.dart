import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/teks.dart';

/// Halaman Nama Kedai — nama, alamat, baris bawah resit, saiz kertas.
class SkrinTetapanKedai extends StatefulWidget {
  const SkrinTetapanKedai({super.key});

  @override
  State<SkrinTetapanKedai> createState() => _SkrinTetapanKedaiState();
}

class _SkrinTetapanKedaiState extends State<SkrinTetapanKedai> {
  final _namaCtl = TextEditingController();
  final _alamatCtl = TextEditingController();
  final _kakiCtl = TextEditingController();
  int _saiz = 58;
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _namaCtl.dispose();
    _alamatCtl.dispose();
    _kakiCtl.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    final t = await Db.tetapan();
    if (!mounted) return;
    setState(() {
      _namaCtl.text = (t['nama_kedai'] as String?) ?? '';
      _alamatCtl.text = (t['baris_alamat'] as String?) ?? '';
      _kakiCtl.text = (t['kaki_resit'] as String?) ?? 'Terima kasih';
      _saiz = (t['saiz_kertas'] as int?) ?? 58;
      _memuat = false;
    });
  }

  Future<void> _selesai() async {
    final nama = _namaCtl.text.trim();
    if (nama.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(T.namaKedaiKosong)),
      );
      return;
    }

    await Db.simpanTetapan(
      namaKedai: nama,
      barisAlamat: _alamatCtl.text.trim(),
      kakiResit:
          _kakiCtl.text.trim().isEmpty ? 'Terima kasih' : _kakiCtl.text.trim(),
      saizKertas: _saiz,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(T.disimpan)),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(T.namaKedai),
        actions: [
          TextButton(
            onPressed: _selesai,
            child: Text(T.selesai,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                TextField(
                  controller: _namaCtl,
                  decoration: InputDecoration(
                    labelText: T.namaKedai,
                    hintText: T.contohNamaKedai,
                    border: const OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _alamatCtl,
                  decoration: InputDecoration(
                    labelText: T.barisAlamat,
                    hintText: T.contohAlamat,
                    helperText: T.pilihan,
                    border: const OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _kakiCtl,
                  decoration: InputDecoration(
                    labelText: T.barisBawahResit,
                    hintText: 'Terima kasih',
                    border: const OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 24),
                Text(T.saizKertas,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 58, label: Text('58 mm')),
                    ButtonSegment(value: 80, label: Text('80 mm')),
                  ],
                  selected: {_saiz},
                  onSelectionChanged: (s) => setState(() => _saiz = s.first),
                ),
                const SizedBox(height: 8),
                Text(
                  T.notaSaizKertas,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: _selesai,
                    child: Text(T.selesai,
                        style: const TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
    );
  }
}
