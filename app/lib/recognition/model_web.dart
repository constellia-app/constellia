import 'dart:typed_data';

const modelAvailable = false;

class ConstellationModel {
  static Future<ConstellationModel> load() => throw UnsupportedError('no model in the browser');

  Future<Float32List> run(Float32List input) => throw UnsupportedError('no model in the browser');
}
