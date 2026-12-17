import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../analysis.dart';
import 'model.dart' if (dart.library.js_interop) 'model_web.dart';
import 'star_detection.dart';
import 'star_map.dart';
import 'yolo.dart';

const yoloClasses = [
  'Ursa Major',
  'Ursa Minor',
  'Cassiopeia',
  'Orion',
  'Cygnus',
  'Lyra',
  'Aquila',
  'Pegasus',
  'Andromeda',
  'Perseus',
  'Taurus',
  'Leo',
];

class Recognizer {
  final ConstellationModel model;

  const Recognizer(this.model);

  static Future<Recognizer?> load() async {
    if (!modelAvailable) {
      return null;
    }
    return Recognizer(await ConstellationModel.load());
  }

  Future<Analysis> analyse(Uint8List photo) async {
    final detection = await compute(detectStars, photo);
    final map = mapFromDetection(detection);
    final boxes = readOutput(await model.run(modelInput(map)), yoloClasses.length);
    final scale = MapScale(detection.width, detection.height);
    return Analysis(
      photo,
      detection.width,
      detection.height,
      [
        for (final box in boxes)
          FoundConstellation(yoloClasses[box.yoloClass], box.confidence, toRect(scale.toPhoto(box.box))),
      ],
      const <String>{},
      const [],
      const [],
      const [],
    );
  }
}

Rect toRect(Rectangle<double> box) => Rect.fromLTWH(box.left, box.top, box.width, box.height);
