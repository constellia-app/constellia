import 'dart:math';

import 'sky_data.dart';

const boxMargin = 0.15;
const drawingTolerance = 0.05; // a star falls on a point within 5 % of the size of the drawing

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

class Identifier {
  final SkyData sky;

  Identifier(this.sky);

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
}

bool inside(Complex z, Rectangle<double> box) =>
    z.re >= box.left && z.re <= box.right && z.im >= box.top && z.im <= box.bottom;
