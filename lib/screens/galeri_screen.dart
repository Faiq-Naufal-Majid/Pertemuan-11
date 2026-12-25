import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart'; // <-- tambahkan ini
import '../widgets/foto_card.dart';
import 'daftar_berkas_screen.dart';
import 'detail_foto_screen.dart';

class GaleriScreen extends StatelessWidget {
  const GaleriScreen({super.key});

  Future<void> _ambilFoto(BuildContext context, bool dariKamera) async {
    // 1. Cek izin dulu sebelum membuka kamera/galeri
    final statusIzin = dariKamera
        ? await mintaIzinKamera()
        : await mintaIzinGaleri();

    if (!context.mounted) return;

    if (statusIzin == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }

    if (statusIzin == StatusIzin.ditolakPermanen) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Izin Diperlukan'),
          content: Text(
            dariKamera
                ? 'Izin kamera ditolak permanen. Aktifkan izin melalui Pengaturan aplikasi.'
                : 'Izin galeri ditolak permanen. Aktifkan izin melalui Pengaturan aplikasi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                bukaPengaturanAplikasi();
              },
              child: const Text('Buka Pengaturan'),
            ),
          ],
        ),
      );
      return;
    }

    // 2. Kalau izin sudah diberikan, lanjut ambil & simpan foto permanen
    final provider = context.read<DokumentasiProvider>();
    final berhasil = await provider.ambilDanSimpanFoto(dariKamera: dariKamera);
    if (!context.mounted) return;
    final pesan = berhasil
        ? 'Foto tersimpan permanen.'
        : (provider.pesanError ?? 'Pengambilan foto dibatalkan.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DokumentasiProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dokumentasi Lapangan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.folder_open),
            tooltip: 'Daftar Berkas',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DaftarBerkasScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.photo_library),
            tooltip: 'Pilih dari Galeri',
            onPressed: () => _ambilFoto(context, false),
          ),
        ],
      ),
      body: provider.isLoading && provider.daftarFoto.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : provider.daftarFoto.isEmpty
              ? const Center(
                  child: Text('Belum ada foto. Ambil foto pertama Anda.'),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: provider.daftarFoto.length,
                  itemBuilder: (context, indeks) {
                    final foto = provider.daftarFoto[indeks];
                    return FotoCard(
                      foto: foto,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailFotoScreen(
                              foto: foto,
                              pathFoto: foto.pathTampil,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _ambilFoto(context, true),
        tooltip: 'Ambil Foto',
        child: const Icon(Icons.camera_alt),
      ),
    );
  }
}