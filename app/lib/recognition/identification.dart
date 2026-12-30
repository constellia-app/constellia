import 'dart:math';

import 'sky_data.dart';

const boxMargin = 0.15;
const drawingTolerance = 0.05; // a star falls on a point within 5 % of the size of the drawing
const namingTolerancePx = 5.0;
const focalRange = 0.3;
const focalTries = 31;
const candidatesPerPoint = 2;
const refinements = 3;
const maxErrorDeg = 0.35;
const minNamed = 4;
const squarings = 30;

class Vector {
  final double x;
  final double y;
  final double z;

  const Vector(this.x, this.y, this.z);

  factory Vector.star(SkyStar star) {
    final ra = star.ra * pi / 180;
    final dec = star.dec * pi / 180;
    return Vector(cos(dec) * cos(ra), cos(dec) * sin(ra), sin(dec));
  }

  Vector operator +(Vector o) => Vector(x + o.x, y + o.y, z + o.z);
  double dot(Vector o) => x * o.x + y * o.y + z * o.z;
  Vector cross(Vector o) => Vector(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  Vector normalised() {
    final n = sqrt(dot(this));
    return Vector(x / n, y / n, z / n);
  }
}

class Rotation {
  final List<double> m;

  const Rotation(this.m);

  Vector apply(Vector v) => Vector(m[0] * v.x + m[1] * v.y + m[2] * v.z, m[3] * v.x + m[4] * v.y + m[5] * v.z,
      m[6] * v.x + m[7] * v.y + m[8] * v.z);
}

class Complex {
  final double re;
  final double im;

  const Complex(this.re, this.im);

  Complex operator +(Complex o) => Complex(re + o.re, im + o.im);
  Complex operator -(Complex o) => Complex(re - o.re, im - o.im);
  Complex operator *(Complex o) => Complex(re * o.re - im * o.im, re * o.im + im * o.re);
  Complex operator /(Complex o) {
    final d = o.re * o.re + o.im * o.im;
    return Complex((re * o.re + im * o.im) / d, (im * o.re - re * o.im) / d);
  }

  double get abs => sqrt(re * re + im * im);
}

class Orientation {
  final double focal;
  final Rotation rotation;
  final double errorDeg;

  const Orientation(this.focal, this.rotation, this.errorDeg);
}

class Identification {
  final Drawing drawing;
  final Orientation orientation;
  final List<SkyStar?> names;

  const Identification(this.drawing, this.orientation, this.names);
}

class Identifier {
  final SkyData sky;
  final List<Vector> directions;

  Identifier(this.sky) : directions = [for (final star in sky.stars) Vector.star(star)];

  List<Complex> flatDrawing(List<int> hips) {
    final stars = [for (final hip in hips) Vector.star(sky.byHip[hip]!)];
    final center = stars.reduce((a, b) => a + b).normalised();
    final east = const Vector(0, 0, 1).cross(center).normalised();
    final north = center.cross(east);
    return [for (final d in stars) Complex(d.dot(east) / d.dot(center), d.dot(north) / d.dot(center))];
  }

  Map<int, int> fitDrawing(List<Point<double>> points, Rectangle<double> box, Drawing drawing) {
    final hips = drawing.hips;
    final flat = flatDrawing(hips);
    var drawingSize = 0.0;
    for (var a = 0; a < flat.length; a++) {
      for (var b = a + 1; b < flat.length; b++) {
        drawingSize = max(drawingSize, (flat[a] - flat[b]).abs);
      }
    }
    final wide = Rectangle(box.left - boxMargin * box.width, box.top - boxMargin * box.height,
        box.width * (1 + 2 * boxMargin), box.height * (1 + 2 * boxMargin));
    final photo = [for (final p in points) Complex(p.x, p.y)];
    final candidates = [for (var i = 0; i < photo.length; i++) if (inside(photo[i], wide)) i];

    // two stars are enough to place the drawing, so we try every pair of stars on every pair of points
    var best = <int, int>{};
    var bestError = double.infinity;
    for (var a = 0; a < hips.length; a++) {
      for (var b = 0; b < hips.length; b++) {
        if (a == b) continue;
        for (final p in candidates) {
          for (final q in candidates) {
            if (p == q) continue;
            final scale = (photo[q] - photo[p]) / (flat[b] - flat[a]);
            final placed = [for (final z in flat) scale * (z - flat[a]) + photo[p]];
            if (!placed.every((z) => inside(z, wide))) continue;
            final tolerance = drawingTolerance * scale.abs * drawingSize;
            final found = <int, int>{};
            var error = 0.0;
            for (var k = 0; k < placed.length; k++) {
              var closest = -1;
              var distance = double.infinity;
              for (final c in candidates) {
                final d = (photo[c] - placed[k]).abs;
                if (d < distance) {
                  distance = d;
                  closest = c;
                }
              }
              if (distance < tolerance) {
                found[hips[k]] = closest;
                error += distance;
              }
            }
            if (found.length > best.length || (found.length == best.length && error < bestError)) {
              best = found;
              bestError = error;
            }
          }
        }
      }
    }
    if (best.length < 3 || 2 * best.length <= hips.length) {
      return {};
    }
    return best;
  }

  Orientation orient(List<Point<double>> points, int width, int height, List<(int, SkyStar)> pairs, double guess) {
    final sky = [for (final (_, star) in pairs) Vector.star(star)];
    Orientation? best;
    for (var k = 0; k < focalTries; k++) {
      final focal = guess * (1 - focalRange + 2 * focalRange * k / (focalTries - 1));
      final measured = [for (final (i, _) in pairs) pixelDirection(points[i], width, height, focal)];
      final rotation = bestRotation(measured, sky);
      final error = angularError(measured, sky, rotation);
      if (best == null || error < best.errorDeg) {
        best = Orientation(focal, rotation, error);
      }
    }
    return best!;
  }

  List<SkyStar?> nameAll(List<Point<double>> points, int width, int height, Orientation orientation) {
    final names = List<SkyStar?>.filled(points.length, null);
    var tried = 0;
    // the catalogue starts with the brightest stars, so a point gets the brightest star near it
    for (var i = 0; i < sky.stars.length && tried < candidatesPerPoint * points.length; i++) {
      final placed = place(i, orientation, width, height);
      if (placed == null) continue;
      tried++;
      var closest = 0;
      var distance = double.infinity;
      for (var p = 0; p < points.length; p++) {
        final d = placed.distanceTo(points[p]);
        if (d < distance) {
          distance = d;
          closest = p;
        }
      }
      if (distance < namingTolerancePx && names[closest] == null) {
        names[closest] = sky.stars[i];
      }
    }
    return names;
  }

  Point<double>? place(int index, Orientation orientation, int width, int height) {
    final camera = orientation.rotation.apply(directions[index]);
    if (camera.z <= 0) return null;
    final x = width / 2 + orientation.focal * camera.x / camera.z;
    final y = height / 2 + orientation.focal * camera.y / camera.z;
    if (x < 0 || x >= width || y < 0 || y >= height) return null;
    return Point(x, y);
  }

  Identification? identify(List<Point<double>> points, int width, int height, Rectangle<double> box, Drawing drawing) {
    final fitted = fitDrawing(points, box, drawing);
    if (fitted.isEmpty) return null;
    // we orient with the stars of the drawing, name everything, then start again with all the named stars
    var pairs = [for (final MapEntry(key: hip, value: i) in fitted.entries) (i, sky.byHip[hip]!)];
    var focal = firstFocal(points, pairs);
    late Orientation orientation;
    late List<SkyStar?> names;
    for (var r = 0; r < refinements; r++) {
      orientation = orient(points, width, height, pairs, focal);
      focal = orientation.focal;
      names = nameAll(points, width, height, orientation);
      pairs = [for (var i = 0; i < names.length; i++) if (names[i] != null) (i, names[i]!)];
      if (pairs.length < minNamed) return null;
    }
    if (orientation.errorDeg > maxErrorDeg) return null;
    return Identification(drawing, orientation, names);
  }
}

bool inside(Complex z, Rectangle<double> box) =>
    z.re >= box.left && z.re <= box.right && z.im >= box.top && z.im <= box.bottom;

Vector pixelDirection(Point<double> p, int width, int height, double focal) =>
    Vector(p.x - width / 2, p.y - height / 2, focal).normalised();

// method of Horn: the same rotation as the Kabsch algorithm of the Python, without an SVD
Rotation bestRotation(List<Vector> measured, List<Vector> sky) {
  var sxx = 0.0, sxy = 0.0, sxz = 0.0, syx = 0.0, syy = 0.0, syz = 0.0, szx = 0.0, szy = 0.0, szz = 0.0;
  for (var i = 0; i < sky.length; i++) {
    final s = sky[i];
    final m = measured[i];
    sxx += s.x * m.x;
    sxy += s.x * m.y;
    sxz += s.x * m.z;
    syx += s.y * m.x;
    syy += s.y * m.y;
    syz += s.y * m.z;
    szx += s.z * m.x;
    szy += s.z * m.y;
    szz += s.z * m.z;
  }
  // n is added on the diagonal so that the largest eigenvalue is also the largest in absolute value
  final n = sky.length.toDouble();
  var power = [
    [sxx + syy + szz + n, syz - szy, szx - sxz, sxy - syx],
    [syz - szy, sxx - syy - szz + n, sxy + syx, szx + sxz],
    [szx - sxz, sxy + syx, -sxx + syy - szz + n, syz + szy],
    [sxy - syx, szx + sxz, syz + szy, -sxx - syy + szz + n],
  ];
  for (var k = 0; k < squarings; k++) {
    power = squared(power);
  }
  var column = 0;
  var largest = 0.0;
  for (var c = 0; c < 4; c++) {
    var norm = 0.0;
    for (var r = 0; r < 4; r++) {
      norm += power[r][c] * power[r][c];
    }
    if (norm > largest) {
      largest = norm;
      column = c;
    }
  }
  final w = power[0][column] / sqrt(largest);
  final x = power[1][column] / sqrt(largest);
  final y = power[2][column] / sqrt(largest);
  final z = power[3][column] / sqrt(largest);
  return Rotation([
    1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y),
    2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x),
    2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y),
  ]);
}

List<List<double>> squared(List<List<double>> a) {
  final product = [
    for (var i = 0; i < 4; i++)
      [for (var j = 0; j < 4; j++) a[i][0] * a[0][j] + a[i][1] * a[1][j] + a[i][2] * a[2][j] + a[i][3] * a[3][j]],
  ];
  final largest = product.expand((row) => row).fold(0.0, (m, v) => max(m, v.abs()));
  return [for (final row in product) [for (final v in row) v / largest]];
}

double angularError(List<Vector> measured, List<Vector> sky, Rotation rotation) {
  var sum = 0.0;
  for (var i = 0; i < sky.length; i++) {
    final degrees = acos(min(1.0, measured[i].dot(rotation.apply(sky[i])))) * 180 / pi;
    sum += degrees * degrees;
  }
  return sqrt(sum / sky.length);
}

double firstFocal(List<Point<double>> points, List<(int, SkyStar)> pairs) {
  final (i, a) = pairs[0];
  final (j, b) = pairs[1];
  final angle = acos(min(1.0, Vector.star(a).dot(Vector.star(b))));
  return points[i].distanceTo(points[j]) / angle;
}
