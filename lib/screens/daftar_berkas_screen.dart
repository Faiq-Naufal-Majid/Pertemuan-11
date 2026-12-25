import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/format_ukuran.dart';
import 'detail_foto_screen.dart';

enum ModeUrut {
  terbaru,
  terlama,
  terbesar,
  terkecil,
}

class DaftarBerkasScreen extends StatefulWidget {
  const DaftarBerkasScreen({super.key});

  @override
  State<DaftarBerkasScreen> createState() => _DaftarBerkasScreenState();
}

class _DaftarBerkasScreenState extends State<DaftarBerkasScreen> {
  late Future<List<(File, int, DateTime)>> _berkasFuture;
  final TextEditingController _cariController = TextEditingController();
  String _kataKunci = '';
  ModeUrut _modeUrut = ModeUrut.terbaru;

  @override
  void initState() {
    super.initState();
    _berkasFuture = _muatBerkas();
  }

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  Future<List<(File, int, DateTime)>> _muatBerkas() async {
    final provider = context.read<DokumentasiProvider>();
    final berkas = await provider.daftarBerkas();
    final hasil = <(File, int, DateTime)>[];
    for (final b in berkas) {
      final stat = await b.stat();
      hasil.add((b, stat.size, stat.modified));
    }
    return hasil;
  }

  void _segarkan() {
    setState(() {
      _berkasFuture = _muatBerkas();
    });
  }

  List<(File, int, DateTime)> _urutkanDaftar(
    List<(File, int, DateTime)> sumber,
  ) {
    final salinan = List<(File, int, DateTime)>.from(sumber);
    switch (_modeUrut) {
      case ModeUrut.terbaru:
        salinan.sort((a, b) => b.$3.compareTo(a.$3));
        break;
      case ModeUrut.terlama:
        salinan.sort((a, b) => a.$3.compareTo(b.$3));
        break;
      case ModeUrut.terbesar:
        salinan.sort((a, b) => b.$2.compareTo(a.$2));
        break;
      case ModeUrut.terkecil:
        salinan.sort((a, b) => a.$2.compareTo(b.$2));
        break;
    }
    return salinan;
  }

  String _labelUrut(ModeUrut mode) {
    switch (mode) {
      case ModeUrut.terbaru:
        return 'Tanggal (Terbaru)';
      case ModeUrut.terlama:
        return 'Tanggal (Terlama)';
      case ModeUrut.terbesar:
        return 'Ukuran (Terbesar)';
      case ModeUrut.terkecil:
        return 'Ukuran (Terkecil)';
    }
  }

  bool _berkasGambar(String path) {
    final p = path.toLowerCase();
    return p.endsWith('.jpg') || p.endsWith('.jpeg') || p.endsWith('.png');
  }

  Future<void> _konfirmasiHapus(File berkas) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Berkas'),
        content: Text('Hapus ${namaBerkas(berkas.path)} dari penyimpanan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (setuju != true || !mounted) return;
    await context.read<DokumentasiProvider>().hapusBerkasDariPath(berkas.path);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Berkas dihapus dari penyimpanan.')),
    );
    _segarkan();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Berkas'),
        actions: [
          PopupMenuButton<ModeUrut>(
            icon: const Icon(Icons.sort),
            tooltip: 'Urutkan Berkas',
            initialValue: _modeUrut,
            onSelected: (mode) {
              setState(() => _modeUrut = mode);
            },
            itemBuilder: (context) => ModeUrut.values
                .map(
                  (mode) => PopupMenuItem<ModeUrut>(
                    value: mode,
                    child: Row(
                      children: [
                        if (mode == _modeUrut)
                          const Icon(Icons.check, size: 18)
                        else
                          const SizedBox(width: 18),
                        const SizedBox(width: 8),
                        Text(_labelUrut(mode)),
                      ],
                    ),
                  ),
                ) 
                .toList(),

          ),
          IconButton(
            icon: const Icon(Icons.save_alt),
            tooltip: 'Backup JSON',
            onPressed: () async {
              final provider = context.read<DokumentasiProvider>();
              final path = await provider.backupCatatan();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    path != null
                        ? 'Backup tersimpan: ${namaBerkas(path)}'
                        : (provider.pesanError ?? 'Gagal membuat backup.'),
                  ),
                ),
              );
              _segarkan();
            },
          ),
          IconButton(
            icon: const Icon(Icons.restore),
            tooltip: 'Restore JSON',
            onPressed: () async {
              final provider = context.read<DokumentasiProvider>();
              final jumlah = await provider.restoreCatatan();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    jumlah != null
                        ? 'Restore berhasil ($jumlah entri dimuat).'
                        : (provider.pesanError ?? 'Gagal melakukan restore.'),
                  ),
                ),
              );
              _segarkan();
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan',
            onPressed: _segarkan,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _cariController,
              decoration: InputDecoration(
                hintText: 'Cari nama berkas...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _kataKunci.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _cariController.clear();
                          setState(() => _kataKunci = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
              onChanged: (nilai) {
                setState(() {
                  _kataKunci = nilai.trim().toLowerCase();
                });
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<(File, int, DateTime)>>(
              future: _berkasFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Gagal membaca berkas: ${snapshot.error}'),
                  );
                }
                final semuaBerkas = snapshot.data ?? [];
                if (semuaBerkas.isEmpty) {
                  return const Center(
                    child: Text('Belum ada berkas di penyimpanan permanen.'),
                  );
                }

                // Filter real-time berdasarkan nama berkas
                final terfilter = _kataKunci.isEmpty
                    ? semuaBerkas
                    : semuaBerkas
                        .where(
                          (item) => namaBerkas(item.$1.path)
                              .toLowerCase()
                              .contains(_kataKunci),
                        )
                        .toList();

                if (terfilter.isEmpty) {
                  return Center(
                    child: Text(
                      'Tidak ada berkas yang cocok dengan "$_kataKunci".',
                    ),
                  );
                }

                // Urutkan salinan daftar tanpa reload penyimpanan
                final daftar = _urutkanDaftar(terfilter);

                return ListView.builder(
                  itemCount: daftar.length,
                  itemBuilder: (context, indeks) {
                    final (berkas, ukuran, diubah) = daftar[indeks];
                    final gambar = _berkasGambar(berkas.path);
                    return ListTile(
                      leading: gambar
                          ? Image.file(
                              berkas,
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            )
                          : const Icon(Icons.description, size: 40),
                      title: Text(namaBerkas(berkas.path)),
                      subtitle: Text(
                        '${formatUkuran(ukuran)} · ${formatTanggal(diubah)}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        tooltip: 'Hapus berkas',
                        onPressed: () => _konfirmasiHapus(berkas),
                      ),
                      onTap: gambar
                          ? () {
                              final provider =
                                  context.read<DokumentasiProvider>();
                              final cocok = provider.daftarFoto.where(
                                (item) => item.pathTampil == berkas.path,
                              );
                              if (cocok.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Metadata foto tidak ditemukan.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              final foto = cocok.first;
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DetailFotoScreen(
                                    foto: foto,
                                    pathFoto: foto.pathTampil,
                                  ),
                                ),
                              );
                            }
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}