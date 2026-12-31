import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../analysis.dart';
import 'camera_frame.dart';
import 'model.dart' if (dart.library.js_interop) 'model_web.dart';
import 'sky_data.dart';
import 'star_detection.dart';
import 'star_map.dart';
import 'star_naming.dart';
import 'yolo.dart';

const starsFile = 'assets/stars.csv';
const constellationsFile = 'assets/constellations.json';

class Recognizer {
  final ConstellationModel model;
  final SkyData sky;

  const Recognizer(this.model, this.sky);

  static Future<Recognizer?> load() async {
    if (!modelAvailable) {
      return null;
    }
    final sky = SkyData.parse(await rootBundle.loadString(starsFile), await rootBundle.loadString(constellationsFile));
    return Recognizer(await ConstellationModel.load(), sky);
  }

  Future<Analysis> analyse(Uint8List photo) async {
    final clock = Stopwatch()..start();
    return _recognise(photo, await compute(detectStars, photo), clock);
  }

  Future<Analysis> analyseFrame(CameraFrame frame) async {
    final clock = Stopwatch()..start();
    return _recognise(Uint8List(0), await compute(detectFrame, frame), clock);
  }

  Future<Analysis> _recognise(Uint8List photo, Detection detection, Stopwatch clock) async {
    final durations = <String, int>{};
    void stepDone(String step) {
      durations[step] = clock.elapsedMilliseconds;
      clock.reset();
    }

    stepDone('detection');
    final map = mapFromDetection(detection);
    stepDone('map');
    final classes = sky.drawings.where((drawing) => drawing.yoloClass != null).length;
    final boxes = readOutput(await model.run(modelInput(map)), classes);
    stepDone('yolo');
    final naming = await compute(nameStars, NamingRequest(detection, boxes, sky));
    stepDone('identification');
    final scale = MapScale(detection.width, detection.height);
    return Analysis(
      photo,
      detection.width,
      detection.height,
      [
        for (final box in boxes)
          if (sky.byYoloClass(box.yoloClass) case final drawing?)
            FoundConstellation(drawing.name, box.confidence, toRect(scale.toPhoto(box.box))),
      ],
      naming.confirmed,
      naming.stars,
      naming.computed,
      naming.lines,
      labels: naming.labels,
      durations: durations,
    );
  }
}

Rect toRect(Rectangle<double> box) => Rect.fromLTWH(box.left, box.top, box.width, box.height);
