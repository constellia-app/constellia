import 'dart:convert';

class SkyStar {
  final int hip;
  final double ra;
  final double dec;
  final double magnitude;
  final String name;
  final String constellation;

  const SkyStar(this.hip, this.ra, this.dec, this.magnitude, this.name, this.constellation);

  String get label => name.isEmpty ? 'HIP $hip' : name;
}

class Drawing {
  final String name;
  final int? yoloClass; // null for a constellation that YOLO does not know
  final List<(int, int)> lines;

  const Drawing(this.name, this.yoloClass, this.lines);

  List<int> get hips => ({for (final (a, b) in lines) ...[a, b]}.toList()..sort());
}

class SkyData {
  final List<SkyStar> stars;
  final Map<int, SkyStar> byHip;
  final List<Drawing> drawings;

  SkyData(this.stars, this.drawings) : byHip = {for (final star in stars) star.hip: star};

  factory SkyData.parse(String starsCsv, String constellationsJson) {
    final stars = <SkyStar>[];
    for (final line in const LineSplitter().convert(starsCsv).skip(1)) {
      final f = line.split(',');
      stars.add(SkyStar(int.parse(f[0]), double.parse(f[1]), double.parse(f[2]), double.parse(f[3]), f[4], f[5]));
    }
    final json = jsonDecode(constellationsJson) as Map<String, dynamic>;
    final drawings = [
      for (final c in json['constellations'] as List)
        Drawing(c['name'] as String, c['yolo_class'] as int?,
            [for (final l in c['lines'] as List) (l[0] as int, l[1] as int)]),
    ];
    return SkyData(stars, drawings);
  }

  Drawing? byYoloClass(int yoloClass) {
    for (final drawing in drawings) {
      if (drawing.yoloClass == yoloClass) {
        return drawing;
      }
    }
    return null;
  }
}
