import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_litert/flutter_litert.dart';

class CatalogImageEmbedder {
  CatalogImageEmbedder._(this._interpreter);

  static const _modelAsset = 'assets/models/mobilenet_v3_small.tflite';
  static const _imageSize = 224;
  static const _decodeWidth = 360;
  static const _channels = 3;
  static const _embeddingSize = 1024;
  final Interpreter _interpreter;

  static Future<CatalogImageEmbedder> create() async {
    final interpreter = await Interpreter.fromAsset(
      _modelAsset,
      options: InterpreterOptions()..threads = 2,
    );
    return CatalogImageEmbedder._(interpreter);
  }

  Future<List<Float32List>> embed(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: _decodeWidth,
      allowUpscaling: false,
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        final width = frame.image.width.toDouble();
        final height = frame.image.height.toDouble();
        final square = math.min(width, height) * 0.85;
        return [
          await _embedRegion(
            frame.image,
            ui.Rect.fromLTWH(0, 0, width, height),
          ),
          // A second view reduces the influence of tables and photo backgrounds.
          await _embedRegion(
            frame.image,
            ui.Rect.fromLTWH(
              (width - square) / 2,
              height > width ? (height - square) * 0.8 : (height - square) / 2,
              square,
              square,
            ),
          ),
        ];
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  Future<Float32List> _embedRegion(ui.Image source, ui.Rect region) async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      source,
      region,
      const ui.Rect.fromLTWH(0, 0, _imageSize * 1.0, _imageSize * 1.0),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(_imageSize, _imageSize);
      try {
        final pixels = await image.toByteData();
        final rgba = pixels!.buffer.asUint8List(
          pixels.offsetInBytes,
          pixels.lengthInBytes,
        );
        final input = Float32List(_imageSize * _imageSize * _channels);
        for (var i = 0, j = 0; i < rgba.length; i += 4) {
          input[j++] = rgba[i] / 255;
          input[j++] = rgba[i + 1] / 255;
          input[j++] = rgba[i + 2] / 255;
        }
        final output = Float32List(_embeddingSize);
        _interpreter.run(input.buffer, output.buffer);
        return output;
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
  }

  void close() => _interpreter.close();
}
