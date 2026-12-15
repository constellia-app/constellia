import 'dart:math';
import 'dart:typed_data';

import 'star_map.dart';

const minConfidence = 0.25;
const maxOverlap = 0.7;

class FoundBox {
  final int yoloClass;
  final double confidence;
  final Rectangle<double> box;

  const FoundBox(this.yoloClass, this.confidence, this.box);
}

Float32List modelInput(Uint8List map) {
  final pixels = mapSize * mapSize;
  final input = Float32List(3 * pixels);
  for (var i = 0; i < pixels; i++) {
    final value = map[i] / 255;
    input[i] = value;
    input[pixels + i] = value;
    input[2 * pixels + i] = value;
  }
  return input;
}

List<FoundBox> readOutput(Float32List output, int classCount) {
  final candidates = output.length ~/ (4 + classCount);
  final found = <FoundBox>[];
  for (var k = 0; k < candidates; k++) {
    var bestClass = 0;
    var score = 0.0;
    for (var c = 0; c < classCount; c++) {
      final s = output[(4 + c) * candidates + k];
      if (s > score) {
        score = s;
        bestClass = c;
      }
    }
    if (score < minConfidence) {
      continue;
    }
    final width = output[2 * candidates + k] * mapSize;
    final height = output[3 * candidates + k] * mapSize;
    final left = output[k] * mapSize - width / 2;
    final top = output[candidates + k] * mapSize - height / 2;
    found.add(FoundBox(bestClass, score, Rectangle(left, top, width, height)));
  }
  return keepBest(found);
}

List<FoundBox> keepBest(List<FoundBox> boxes) {
  final sorted = [...boxes]..sort((a, b) => b.confidence.compareTo(a.confidence));
  final kept = <FoundBox>[];
  for (final box in sorted) {
    if (!kept.any((k) => k.yoloClass == box.yoloClass && overlap(k.box, box.box) > maxOverlap)) {
      kept.add(box);
    }
  }
  return kept;
}

double overlap(Rectangle<double> a, Rectangle<double> b) {
  final common = a.intersection(b);
  if (common == null) {
    return 0;
  }
  final commonArea = common.width * common.height;
  return commonArea / (a.width * a.height + b.width * b.height - commonArea);
}
