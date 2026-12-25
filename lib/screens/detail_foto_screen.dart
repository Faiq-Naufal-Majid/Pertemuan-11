import 'dart:io';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import '../models/foto_dokumentasi.dart';
import '../utils/format_ukuran.dart';
import '../utils/izin_perangkat.dart';

class DetailFotoScreen extends StatefulWidget {
  final FotoDokumentasi foto;
  final String pathFoto;

  const DetailFotoScreen({
    super.key,
    required this.foto,
    required this.pathFoto,
  });

  @override
  State<DetailFotoScreen> createState() => _DetailFotoScreenState();
}

class _DetailFotoScreenState extends State<DetailFotoScreen> {
  bool _sedangEkspor = false;

  Future<void> _eksporKeGaleri() async {
    setState(() => _sedangEkspor = true);
    try {
      // Minta izin media gambar sesuai versi Android
      final statusIzin = await mintaIzinGaleri();
      if (!mounted) return;

      if (statusIzin == StatusIzin.ditolak) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Izin galeri ditolak. Tidak dapat mengekspor foto.'),
          ),
        );
        return;
      }

      if (statusIzin == StatusIzin.ditolakPermanen) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Izin Diperlukan'),
            content: const Text(
              'Izin galeri ditolak permanen. Aktifkan izin melalui Pengaturan aplikasi.',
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

      // Gunakan pathPermanen (atau fallback ke widget.pathFoto)
      final sumberPath = widget.foto.pathPermanen ?? widget.pathFoto;
      await Gal.putImage(sumberPath, album: 'Dokumentasi Lapangan');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto berhasil diekspor ke galeri publik.'),
        ),
      );
    } on GalException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengekspor foto: ${e.type.message}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengekspor foto: $e')),
      );
    } finally {
      if (mounted) setState(() => _sedangEkspor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final berkas = File(widget.pathFoto);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.foto.judul),
        actions: [
          IconButton(
            icon: _sedangEkspor
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download),
            tooltip: 'Ekspor ke Galeri Publik',
            onPressed: _sedangEkspor ? null : _eksporKeGaleri,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: InteractiveViewer(
              child: Image.file(
                berkas,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Text('Berkas foto tidak ditemukan di penyimpanan.'),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.foto.keterangan.isNotEmpty)
                  Text(widget.foto.keterangan),
                Text('Diambil: ${formatTanggal(widget.foto.waktuAmbil)}'),
                const SizedBox(height: 8),
                Text(
                  'Path: ${widget.pathFoto}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}