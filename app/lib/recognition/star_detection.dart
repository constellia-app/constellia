import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const maxSide = 1024;
const peakSide = 9; // a star is the brightest pixel of its 9 x 9 square
const surroundingSide = 36;
const minContrast = 15.0;
const maxStars = 25; // with more, the faint false stars hide the constellation from YOLO
const borderDistance = 6;
const sameStarDistance = 4;

class Detection {
  final List<Point<int>> stars;
  final int width;
  final int height;

  const Detection(this.stars, this.width, this.height);
}

class GreyImage {
  final Float32List pixels;
  final int width;
  final int height;

  GreyImage(this.pixels, this.width, this.height);

  double at(int x, int y) => pixels[y * width + x];
}

// finds the stars of a photo, the same way as detection/star_detection.py
class StarDetector {
  final GreyImage image;

  StarDetector(this.image);

  // reads the photo in shades of grey and shrinks it to 1024 px at most
  factory StarDetector.fromFile(Uint8List file) {
    final grey = readBrightness(file) ?? readColours(file);
    final reduction = maxSide / max(grey.width, grey.height);
    return StarDetector(reduction < 1 ? shrink(grey, reduction) : grey);
  }

  // finds every pixel brighter than all its neighbours (star candidates)
  List<int> findPeaks() {
    final localMax = slidingExtreme(image, peakSide, true);
    final localMin = slidingExtreme(image, peakSide, false);
    return [
      for (var i = 0; i < image.pixels.length; i++)
        if (image.pixels[i] == localMax[i] && image.pixels[i] > localMin[i] + 1) i, // not in a flat area
    ];
  }

  Float64List getContrasts(List<int> peaks) {
    final surrounding = boxBlur(image, surroundingSide);
    final excess = Float64List.fromList([for (final i in peaks) image.pixels[i] - surrounding[i]]);
    final ordinary = median(excess);
    final spread = median(Float64List.fromList([for (final e in excess) (e - ordinary).abs()]));
    return Float64List.fromList([for (final e in excess) (e - ordinary) / spread]);
  }

  // checks that the candidate is a small point surrounded by black
  bool isIsolated(double darkest, int x, int y) {
    final halfHeight = darkest + (image.at(x, y) - darkest) / 2;
    final top = max(0, y - borderDistance);
    final bottom = min(image.height - 1, y + borderDistance);
    final left = max(0, x - borderDistance);
    final right = min(image.width - 1, x + borderDistance);
    for (var i = left; i <= right; i++) {
      if (image.at(i, top) > halfHeight || image.at(i, bottom) > halfHeight) {
        return false;
      }
    }
    for (var j = top; j <= bottom; j++) {
      if (image.at(left, j) > halfHeight || image.at(right, j) > halfHeight) {
        return false;
      }
    }
    return true;
  }

  bool isAlreadyFound(List<Point<int>> stars, int x, int y) =>
      stars.any((star) => (star.x - x).abs() <= sameStarDistance && (star.y - y).abs() <= sameStarDistance);

  Detection detect() {
    final peaks = findPeaks();
    final contrasts = getContrasts(peaks);
    final darkestAround = slidingExtreme(image, surroundingSide, false);
    final order = List<int>.generate(peaks.length, (k) => k)..sort((a, b) => contrasts[b].compareTo(contrasts[a]));

    final stars = <Point<int>>[];
    for (final k in order) {
      // contrasts are sorted, so all the next ones are too low
      if (contrasts[k] < minContrast || stars.length == maxStars) {
        break;
      }
      final x = peaks[k] % image.width;
      final y = peaks[k] ~/ image.width;
      if (!isAlreadyFound(stars, x, y) && isIsolated(darkestAround[peaks[k]], x, y)) {
        stars.add(Point(x, y));
      }
    }
    return Detection(stars, image.width, image.height);
  }
}

Detection detectStars(Uint8List file) => StarDetector.fromFile(file).detect();

// reads the brightness stored in the JPEG as it is, like OpenCV does, to find the same stars as the Python
GreyImage? readBrightness(Uint8List file) {
  if (!img.JpegDecoder().isValidFile(file)) {
    return null;
  }
  final jpeg = img.JpegData()..read(file);
  final brightness = jpeg.components.first;
  if (jpeg.components.length == 4 || brightness.hScaleShift != 0 || brightness.vScaleShift != 0) {
    return null;
  }
  final width = jpeg.width!;
  final height = jpeg.height!;
  final pixels = Float32List(width * height);
  for (var y = 0; y < height; y++) {
    final line = brightness.lines[y]!;
    for (var x = 0; x < width; x++) {
      pixels[y * width + x] = line[x].toDouble();
    }
  }
  return turn(GreyImage(pixels, width, height), img.decodeJpgExif(file)?.imageIfd.orientation ?? 1);
}

GreyImage readColours(Uint8List file) {
  final photo = img.decodeImage(file);
  if (photo == null) {
    throw const FormatException('unreadable photo');
  }
  final upright = img.bakeOrientation(photo);
  final rgb = upright.getBytes(order: img.ChannelOrder.rgb);
  final pixels = Float32List(upright.width * upright.height);
  for (var i = 0; i < pixels.length; i++) {
    pixels[i] = (0.299 * rgb[3 * i] + 0.587 * rgb[3 * i + 1] + 0.114 * rgb[3 * i + 2]).roundToDouble();
  }
  return GreyImage(pixels, upright.width, upright.height);
}

// turns the image the way the phone saved it in the photo (EXIF orientation)
GreyImage turn(GreyImage image, int orientation) {
  if (orientation <= 1 || orientation > 8) {
    return image;
  }
  final w = image.width;
  final h = image.height;
  final sideways = orientation >= 5;
  final width = sideways ? h : w;
  final height = sideways ? w : h;
  final pixels = Float32List(w * h);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final (sx, sy) = switch (orientation) {
        2 => (w - 1 - x, y),
        3 => (w - 1 - x, h - 1 - y),
        4 => (x, h - 1 - y),
        5 => (y, x),
        6 => (y, h - 1 - x),
        7 => (w - 1 - y, h - 1 - x),
        _ => (w - 1 - y, x),
      };
      pixels[y * width + x] = image.pixels[sy * w + sx];
    }
  }
  return GreyImage(pixels, width, height);
}

// shrinks the image by averaging the pixels it covers (like cv2.INTER_AREA)
GreyImage shrink(GreyImage image, double reduction) {
  final width = (image.width * reduction).round();
  final height = (image.height * reduction).round();
  final step = 1 / reduction;
  final rows = Float32List(width * image.height);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < width; x++) {
      rows[y * width + x] = areaAverage(image.pixels, y * image.width, 1, image.width, x * step, step);
    }
  }
  final pixels = Float32List(width * height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      pixels[y * width + x] = areaAverage(rows, x, width, image.height, y * step, step).roundToDouble();
    }
  }
  return GreyImage(pixels, width, height);
}

double areaAverage(Float32List values, int start, int gap, int n, double from, double length) {
  final to = min(from + length, n.toDouble());
  var sum = 0.0;
  for (var i = from.floor(); i < to; i++) {
    sum += values[start + i * gap] * (min(i + 1.0, to) - max(i.toDouble(), from));
  }
  return sum / (to - from);
}

// the brightest or darkest pixel of the square around each pixel (like cv2.dilate and cv2.erode)
Float32List slidingExtreme(GreyImage image, int side, bool brightest) {
  final rows = _slidingExtremeLine(image.pixels, image.width, image.height, 1, image.width, side, brightest);
  return _slidingExtremeLine(rows, image.height, image.width, image.width, 1, side, brightest);
}

Float32List _slidingExtremeLine(Float32List source, int length, int lines, int step, int lineGap, int side, bool brightest) {
  final before = side ~/ 2;
  final after = side - 1 - before;
  final out = Float32List(source.length);
  for (var l = 0; l < lines; l++) {
    final start = l * lineGap;
    for (var p = 0; p < length; p++) {
      var result = source[start + p * step];
      for (var q = max(0, p - before); q <= min(length - 1, p + after); q++) {
        final value = source[start + q * step];
        if (brightest ? value > result : value < result) {
          result = value;
        }
      }
      out[start + p * step] = result;
    }
  }
  return out;
}

// the average of the square around each pixel, the borders mirrored (like cv2.blur)
Float32List boxBlur(GreyImage image, int side) {
  final rows = _slidingSum(image.pixels, image.width, image.height, 1, image.width, side);
  final sums = _slidingSum(rows, image.height, image.width, image.width, 1, side);
  for (var i = 0; i < sums.length; i++) {
    sums[i] /= side * side;
  }
  return sums;
}

Float32List _slidingSum(Float32List source, int length, int lines, int step, int lineGap, int side) {
  final before = side ~/ 2;
  final after = side - 1 - before;
  final out = Float32List(source.length);
  for (var l = 0; l < lines; l++) {
    final start = l * lineGap;
    var sum = 0.0;
    for (var q = -before; q <= after; q++) {
      sum += source[start + _mirror(q, length) * step];
    }
    for (var p = 0; p < length; p++) {
      out[start + p * step] = sum;
      sum += source[start + _mirror(p + after + 1, length) * step] - source[start + _mirror(p - before, length) * step];
    }
  }
  return out;
}

int _mirror(int i, int n) {
  while (i < 0 || i >= n) {
    i = i < 0 ? -i : 2 * n - 2 - i;
  }
  return i;
}

double median(Float64List values) {
  final sorted = Float64List.fromList(values)..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2;
}
