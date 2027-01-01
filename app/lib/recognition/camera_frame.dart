import 'dart:math';
import 'dart:typed_data';

import 'star_detection.dart';

const exifOrientations = {0: 1, 90: 6, 180: 3, 270: 8};

class CameraFrame {
  final Uint8List luminance;
  final int width;
  final int height;
  final int bytesPerRow;
  final int rotation;

  const CameraFrame(this.luminance, this.width, this.height, this.bytesPerRow, this.rotation);

  GreyImage toGreyImage() {
    final pixels = Float32List(width * height);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        pixels[y * width + x] = luminance[y * bytesPerRow + x].toDouble();
      }
    }
    final upright = turn(GreyImage(pixels, width, height), exifOrientations[rotation] ?? 1);
    final reduction = maxSide / max(width, height);
    return reduction < 1 ? shrink(upright, reduction) : upright;
  }
}

Detection detectFrame(CameraFrame frame) => StarDetector(frame.toGreyImage()).detect();
