import 'dart:math';

import '../analysis.dart';
import 'identification.dart';
import 'sky_data.dart';
import 'star_detection.dart';
import 'star_map.dart';
import 'yolo.dart';

class NamingRequest {
  final Detection detection;
  final List<FoundBox> boxes;
  final SkyData sky;

  const NamingRequest(this.detection, this.boxes, this.sky);
}

class Naming {
  final Set<String> confirmed;
  final List<NamedStar> stars;
  final List<NamedStar> computed;
  final List<ConstellationLine> lines;

  const Naming(this.confirmed, this.stars, this.computed, this.lines);
}

NamedStar namedStar(Point<double> position, SkyStar star) =>
    NamedStar(position, star.hip, star.label, star.constellation, star.magnitude);

Naming nameStars(NamingRequest request) {
  final detection = request.detection;
  final sky = request.sky;
  final points = [for (final star in detection.stars) Point<double>(star.x.toDouble(), star.y.toDouble())];
  final scale = MapScale(detection.width, detection.height);
  final identifier = Identifier(sky);

  final confirmed = <String>{};
  Identification? best;
  var bestCount = 0;
  for (final box in request.boxes) {
    final drawing = sky.byYoloClass(box.yoloClass);
    if (drawing == null) {
      continue;
    }
    final found = identifier.identify(points, detection.width, detection.height, scale.toPhoto(box.box), drawing);
    if (found == null) {
      continue;
    }
    confirmed.add(drawing.name);
    final count = found.names.where((star) => star != null).length;
    if (count > bestCount) {
      best = found;
      bestCount = count;
    }
  }
  if (best == null) {
    return const Naming({}, [], [], []);
  }

  final stars = <NamedStar>[];
  final positions = <int, Point<double>>{};
  for (var i = 0; i < points.length; i++) {
    final star = best.names[i];
    if (star != null) {
      stars.add(namedStar(points[i], star));
      positions[star.hip] = points[i];
    }
  }
  final seen = positions.keys.toSet();
  final index = {for (var i = 0; i < sky.stars.length; i++) sky.stars[i].hip: i};
  final computed = <NamedStar>[];
  final lines = <ConstellationLine>[];
  for (final drawing in sky.drawings.where((drawing) => confirmed.contains(drawing.name))) {
    for (final hip in drawing.hips) {
      if (positions.containsKey(hip) || !index.containsKey(hip)) {
        continue;
      }
      final position = identifier.place(index[hip]!, best.orientation, detection.width, detection.height);
      if (position != null) {
        positions[hip] = position;
        computed.add(namedStar(position, sky.byHip[hip]!));
      }
    }
    for (final (a, b) in drawing.lines) {
      final start = positions[a];
      final end = positions[b];
      if (start != null && end != null) {
        lines.add(ConstellationLine(start, end, seen.contains(a) && seen.contains(b)));
      }
    }
  }
  return Naming(confirmed, stars, computed, lines);
}
