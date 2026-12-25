import 'package:image_picker/image_picker.dart';

class KameraService {
  final ImagePicker _picker = ImagePicker();

  /// Mengambil foto dari kamera.
  /// Jika [kompres] true, ukuran dan kualitas dikompresi agar hemat penyimpanan.
  Future<String?> ambilDariKamera({
    bool kompres = true,
    double maxWidth = 1280,
    double maxHeight = 1280,
    int imageQuality = 70,
  }) async {
    final XFile? foto = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: kompres ? maxWidth : null,
      maxHeight: kompres ? maxHeight : null,
      imageQuality: kompres ? imageQuality : null,
    );
    return foto?.path;
  }

  /// Memilih foto dari galeri perangkat.
  Future<String?> pilihDariGaleri({
    bool kompres = true,
    double maxWidth = 1280,
    double maxHeight = 1280,
    int imageQuality = 70,
  }) async {
    final XFile? foto = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: kompres ? maxWidth : null,
      maxHeight: kompres ? maxHeight : null,
      imageQuality: kompres ? imageQuality : null,
    );
    return foto?.path;
  }
}