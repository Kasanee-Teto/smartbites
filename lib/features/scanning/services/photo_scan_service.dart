import 'package:flutter/foundation.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:image_picker/image_picker.dart';

class PhotoScanService {
  const PhotoScanService();

  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<XFile?> takePhoto(ImageSource source) => ImagePicker().pickImage(
    source: source,
    maxWidth: 1280,
    maxHeight: 1280,
    imageQuality: 80,
  );

  Future<List<String>> recognize(XFile photo) async {
    if (!supported) return const [];
    final labeler = ImageLabeler(
      options: ImageLabelerOptions(confidenceThreshold: 0.4),
    );
    try {
      final labels = await labeler.processImage(
        InputImage.fromFilePath(photo.path),
      );
      labels.sort((a, b) => b.confidence.compareTo(a.confidence));
      return labels.take(8).map((label) => label.label).toList();
    } finally {
      await labeler.close();
    }
  }
}
