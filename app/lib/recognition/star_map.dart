import 'dart:math';
import 'dart:typed_data';

import 'star_detection.dart';

const mapSize = 640; // the size of the images YOLO works on

// the point of radius 3 that OpenCV draws for each star (cv2.circle with cv2.LINE_AA)
const starPoint = [
  [0, 0, 0, 14, 53, 14, 0, 0, 0],
  [0, 0, 75, 255, 255, 255, 80, 0, 0],
  [0, 100, 255, 255, 255, 255, 255, 101, 0],
  [43, 215, 255, 255, 255, 255, 255, 214, 43],
  [53, 255, 255, 255, 255, 255, 255, 255, 54],
  [39, 215, 255, 255, 255, 255, 255, 215, 39],
  [0, 102, 255, 255, 255, 255, 255, 102, 0],
  [0, 0, 76, 255, 255, 255, 80, 0, 0],
  [0, 0, 0, 14, 54, 14, 0, 0, 0],
];

// fits the whole photo in the square without stretching it, and goes back from the map to the photo
class MapScale {
  final double scale;
  final double offsetX;
  final double offsetY;

  MapScale(int width, int height)
      : scale = mapSize / max(width, height),
        offsetX = (mapSize - width * mapSize / max(width, height)) / 2,
        offsetY = (mapSize - height * mapSize / max(width, height)) / 2;

  Point<double> toMap(Point<num> p) => Point(p.x * scale + offsetX, p.y * scale + offsetY);

  Rectangle<double> toPhoto(Rectangle<double> box) =>
      Rectangle((box.left - offsetX) / scale, (box.top - offsetY) / scale, box.width / scale, box.height / scale);
}

// draws one white point per star on a black square, like StarMap.draw in Python
Uint8List drawMap(List<Point<double>> stars) {
  final map = Uint8List(mapSize * mapSize);
  final half = starPoint.length ~/ 2;
  for (final star in stars) {
    final cx = roundHalfToEven(star.x);
    final cy = roundHalfToEven(star.y);
    for (var j = 0; j < starPoint.length; j++) {
      for (var i = 0; i < starPoint.length; i++) {
        final x = cx + i - half;
        final y = cy + j - half;
        if (x >= 0 && y >= 0 && x < mapSize && y < mapSize) {
          map[y * mapSize + x] = max(map[y * mapSize + x], starPoint[j][i]);
        }
      }
    }
  }
  return map;
}

Uint8List mapFromDetection(Detection detection) {
  final scale = MapScale(detection.width, detection.height);
  return drawMap([for (final star in detection.stars) scale.toMap(star)]);
}

// rounds like Python, a half goes to the even number (2.5 gives 2)
int roundHalfToEven(double value) {
  final floor = value.floorToDouble();
  if (value - floor != 0.5) {
    return value.round();
  }
  return floor.toInt().isEven ? floor.toInt() : floor.toInt() + 1;
}
