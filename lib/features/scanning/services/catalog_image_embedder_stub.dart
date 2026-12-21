import 'dart:typed_data';

class CatalogImageEmbedder {
  static Future<CatalogImageEmbedder> create() async =>
      throw UnsupportedError('Visual matching is unavailable on this platform');

  Future<List<Float32List>> embed(Uint8List bytes) async =>
      throw UnsupportedError('Visual matching is unavailable on this platform');

  void close() {}
}
