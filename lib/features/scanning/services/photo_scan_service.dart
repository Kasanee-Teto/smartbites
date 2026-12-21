import 'dart:math' as math;

import 'package:budget_bites/features/scanning/models/scan_candidate.dart';
import 'package:budget_bites/features/scanning/services/catalog_image_embedder_stub.dart'
    if (dart.library.io) 'package:budget_bites/features/scanning/services/catalog_image_embedder_native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:image_picker/image_picker.dart';

class PhotoScanService {
  const PhotoScanService();

  static const _minimumSimilarity = 0.40;
  static const _foodSimilarity = 0.10;
  static const _generalLabelBonus = 0.12;
  static const _specificLabelBonus = 0.30;
  static final _referenceEmbeddings = <String, List<Float32List>>{};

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

  /// Combines semantic labels with local visual similarity. All returned
  /// candidates are suggestions to be confirmed by the user.
  Future<List<ScanCandidate>> suggest(
    XFile photo,
    List<ScanCandidate> candidates,
    List<String> labels,
  ) async {
    final labelMatches = matchScanLabels(candidates, labels);
    if (!supported) return labelMatches;
    final references = candidates.where((item) => item.imageAsset.isNotEmpty);
    if (references.isEmpty) return labelMatches;
    final embedder = await CatalogImageEmbedder.create();
    try {
      final query = await embedder.embed(await photo.readAsBytes());
      final ranked = <({ScanCandidate item, double score})>[];
      final normalizedLabels = labels
          .map((label) => label.toLowerCase())
          .toSet();
      const foodLabels = {'food', 'cuisine', 'meal', ...generalScanLabels};
      final foodDetected =
          normalizedLabels.any(foodLabels.contains) || labelMatches.isNotEmpty;
      final threshold = foodDetected ? _foodSimilarity : _minimumSimilarity;
      for (final item in references) {
        var reference = _referenceEmbeddings[item.imageAsset];
        if (reference == null) {
          try {
            final data = await rootBundle.load(item.imageAsset);
            reference = await embedder.embed(
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            );
            _referenceEmbeddings[item.imageAsset] = reference;
          } on Exception {
            // Missing or unreadable catalog images still allow label matching.
            continue;
          }
        }
        var similarity = 0.0;
        for (final view in query) {
          for (final candidateView in reference) {
            similarity = math.max(
              similarity,
              _cosineSimilarity(view, candidateView),
            );
          }
        }
        if (similarity < threshold) continue;
        final specific = item.keywords.any(
          (keyword) =>
              normalizedLabels.contains(keyword) &&
              !generalScanLabels.contains(keyword),
        );
        final general = item.keywords.any(normalizedLabels.contains);
        ranked.add((
          item: item,
          score:
              similarity +
              (specific
                  ? _specificLabelBonus
                  : general
                  ? _generalLabelBonus
                  : 0),
        ));
      }
      ranked.sort((a, b) => b.score.compareTo(a.score));
      return [
        ...ranked.map((entry) => entry.item),
        ...labelMatches.where(
          (item) => !ranked.any((entry) => entry.item.id == item.id),
        ),
      ];
    } finally {
      embedder.close();
    }
  }

  double _cosineSimilarity(Float32List a, Float32List b) {
    var dot = 0.0;
    var normA = 0.0;
    var normB = 0.0;
    for (var i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    final denominator = math.sqrt(normA * normB);
    return denominator == 0 ? 0 : dot / denominator;
  }
}
