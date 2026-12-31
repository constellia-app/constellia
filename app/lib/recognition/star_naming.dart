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

const minShareOnPhoto = 0.5;

class Naming {
  final Set<String> confirmed;
  final List<NamedStar> stars;
  final List<NamedStar> computed;
  final List<ConstellationLine> lines;
  final List<ConstellationLabel> labels;

  const Naming(this.confirmed, this.stars, this.computed, this.lines, this.labels);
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
    return const Naming({}, [], [], [], []);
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
  final orientation = best.orientation;
  Point<double>? onPhoto(int hip) {
    final i = index[hip];
    return i == null ? null : identifier.place(i, orientation, detection.width, detection.height);
  }

  final boxed = {for (final box in request.boxes) sky.byYoloClass(box.yoloClass)?.name};
  final computed = <NamedStar>[];
  final lines = <ConstellationLine>[];
  final labels = <ConstellationLabel>[];
  for (final drawing in sky.drawings) {
    final placed = <int, Point<double>>{};
    for (final hip in drawing.hips) {
      final position = positions[hip] ?? onPhoto(hip);
      if (position != null) {
        placed[hip] = position;
      }
    }
    final needed = max(2, (drawing.hips.length * minShareOnPhoto).ceil());
    if (!confirmed.contains(drawing.name) && placed.length < needed) {
      continue;
    }
    for (final MapEntry(key: hip, value: position) in placed.entries) {
      if (!positions.containsKey(hip)) {
        positions[hip] = position;
        computed.add(namedStar(position, sky.byHip[hip]!));
      }
    }
    for (final (a, b) in drawing.lines) {
      final start = placed[a];
      final end = placed[b];
      if (start != null && end != null) {
        lines.add(ConstellationLine(start, end, seen.contains(a) && seen.contains(b)));
      }
    }
    if (!boxed.contains(drawing.name)) {
      final left = placed.values.map((point) => point.x).reduce(min);
      final top = placed.values.map((point) => point.y).reduce(min);
      labels.add(ConstellationLabel(drawing.name, Point(left, top)));
    }
  }
  return Naming(confirmed, stars, computed, lines, labels);
}
