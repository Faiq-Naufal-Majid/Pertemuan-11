import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

/// Layar pratinjau kamera langsung (live preview) menggunakan package camera.
class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  bool _sedangInisialisasi = true;
  bool _sedangMengambil = false;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _siapkanKamera();
  }

  Future<void> _siapkanKamera() async {
    try {
      final statusIzin = await mintaIzinKamera();
      if (statusIzin != StatusIzin.diizinkan) {
        if (!mounted) return;
        setState(() {
          _sedangInisialisasi = false;
          _pesanError = statusIzin == StatusIzin.ditolakPermanen
              ? 'Izin kamera ditolak permanen. Aktifkan melalui Pengaturan aplikasi.'
              : 'Izin kamera ditolak. Berikan izin untuk membuka pratinjau kamera.';
        });
        return;
      }

      final daftarKamera = await availableCameras();
      if (daftarKamera.isEmpty) {
        if (!mounted) return;
        setState(() {
          _sedangInisialisasi = false;
          _pesanError = 'Tidak ada kamera yang tersedia pada perangkat ini.';
        });
        return;
      }

      // Utamakan kamera belakang.
      final kameraBelakang = daftarKamera.firstWhere(
        (kamera) => kamera.lensDirection == CameraLensDirection.back,
        orElse: () => daftarKamera.first,
      );

      final controller = CameraController(
        kameraBelakang,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _sedangInisialisasi = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sedangInisialisasi = false;
        _pesanError = 'Gagal memuat kamera: $e';
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (_sedangMengambil) return;

    setState(() {
      _sedangMengambil = true;
    });

    try {
      final XFile hasil = await controller.takePicture();
      if (!mounted) return;

      final berhasil = await context
          .read<DokumentasiProvider>()
          .tambahFotoDariCache(hasil.path);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            berhasil
                ? 'Foto berhasil diambil & tersimpan permanen.'
                : 'Gagal menyimpan foto.',
          ),
        ),
      );
      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto berhasil diambil')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sedangMengambil = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Pratinjau Kamera Langsung'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _bangunKonten(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: (_controller != null &&
              _controller!.value.isInitialized &&
              _pesanError == null)
          ? FloatingActionButton.large(
              onPressed: _sedangMengambil ? null : _ambilFoto,
              backgroundColor: Colors.white,
              foregroundColor: Colors.deepPurple,
              tooltip: 'Ambil foto',
              child: _sedangMengambil
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.camera_alt),
            )
          : null,
    );
  }

  Widget _bangunKonten() {
    if (_sedangInisialisasi) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_pesanError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography, color: Colors.white70, size: 64),
              const SizedBox(height: 16),
              Text(
                _pesanError!,
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      );
    }

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const Center(
        child: Text(
          'Kamera belum siap.',
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    return Center(
      child: CameraPreview(controller),
    );
  }
}