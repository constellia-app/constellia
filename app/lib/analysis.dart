import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

const examplePhoto = 'assets/example/photo.jpg';
const exampleAnalysis = 'assets/example/analysis.json';

class NamedStar {
  final Point<double> position;
  final int hip;
  final String name;
  final String constellation;
  final double magnitude;

  const NamedStar(this.position, this.hip, this.name, this.constellation, this.magnitude);
}

class ConstellationLine {
  final Point<double> start;
  final Point<double> end;
  final bool seen;

  const ConstellationLine(this.start, this.end, this.seen);
}

class FoundConstellation {
  final String name;
  final double confidence;
  final Rect box;

  const FoundConstellation(this.name, this.confidence, this.box);
}

class ConstellationLabel {
  final String name;
  final Point<double> position;

  const ConstellationLabel(this.name, this.position);
}

class Analysis {
  final Uint8List photo;
  final int width;
  final int height;
  final List<FoundConstellation> constellations;
  final Set<String> confirmed;
  final List<NamedStar> stars;
  final List<NamedStar> computed;
  final List<ConstellationLine> lines;
  final List<ConstellationLabel> labels;
  final Map<String, int> durations;

  const Analysis(this.photo, this.width, this.height, this.constellations, this.confirmed,
      this.stars, this.computed, this.lines, {this.labels = const [], this.durations = const {}});

  Map<String, dynamic> toJson() {
    List star(NamedStar s) => [s.position.x, s.position.y, s.hip, s.name, s.constellation, s.magnitude];

    return {
      'width': width,
      'height': height,
      'constellations': [
        for (final c in constellations)
          {'name': c.name, 'confidence': c.confidence, 'box': [c.box.left, c.box.top, c.box.right, c.box.bottom]},
      ],
      'confirmed': confirmed.toList(),
      'stars': [for (final s in stars) star(s)],
      'computed': [for (final s in computed) star(s)],
      'lines': [for (final l in lines) [l.start.x, l.start.y, l.end.x, l.end.y, l.seen]],
      'labels': [for (final l in labels) [l.name, l.position.x, l.position.y]],
    };
  }

  factory Analysis.fromJson(Map<String, dynamic> json, Uint8List photo) {
    Point<double> point(num x, num y) => Point(x.toDouble(), y.toDouble());
    NamedStar star(List values) => NamedStar(point(values[0], values[1]), values[2] as int,
        values[3] as String, values[4] as String, (values[5] as num).toDouble());
    Rect box(List values) => Rect.fromLTRB((values[0] as num).toDouble(), (values[1] as num).toDouble(),
        (values[2] as num).toDouble(), (values[3] as num).toDouble());

    return Analysis(
      photo,
      json['width'] as int,
      json['height'] as int,
      [
        for (final c in json['constellations'] as List)
          FoundConstellation(c['name'] as String, (c['confidence'] as num).toDouble(), box(c['box'] as List)),
      ],
      {for (final name in json['confirmed'] as List) name as String},
      [for (final s in json['stars'] as List) star(s as List)],
      [for (final s in json['computed'] as List) star(s as List)],
      [
        for (final l in json['lines'] as List)
          ConstellationLine(point(l[0], l[1]), point(l[2], l[3]), l[4] as bool),
      ],
      labels: [
        for (final l in json['labels'] as List? ?? const [])
          ConstellationLabel(l[0] as String, point(l[1], l[2])),
      ],
    );
  }
}
