import 'dart:typed_data';

import 'package:tflite_flutter/tflite_flutter.dart';

const modelFile = 'assets/best.tflite';
const modelThreads = 4;
const modelAvailable = true;

class ConstellationModel {
  final IsolateInterpreter _interpreter;
  final int _outputSize;
  Future<void> _previous = Future.value();

  ConstellationModel._(this._interpreter, this._outputSize);

  static Future<ConstellationModel> load() async {
    final interpreter = await Interpreter.fromAsset(modelFile, options: InterpreterOptions()..threads = modelThreads);
    interpreter.allocateTensors();
    final shape = interpreter.getOutputTensor(0).shape;
    final isolate = await IsolateInterpreter.create(address: interpreter.address);
    return ConstellationModel._(isolate, shape.reduce((a, b) => a * b));
  }

  Future<Float32List> run(Float32List input) {
    final result = _previous.then((_) async {
      final output = Float32List(_outputSize);
      await _interpreter.run(input.buffer, output.buffer);
      return output;
    });
    _previous = result.then((_) {}, onError: (_) {});
    return result;
  }
}
