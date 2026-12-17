import 'dart:io';
import 'package:image/image.dart' as img;

// Resize the original artwork for native splash screens without redrawing it.
void main() {
  final source = img.decodePng(
    File('assets/branding/akis-icon.png').readAsBytesSync(),
  )!;
  for (final entry in {
    'akis-splash.png': 768,
    'akis-header.png': 144,
  }.entries) {
    final resized = img.copyResize(
      source,
      width: entry.value,
      height: entry.value,
      interpolation: img.Interpolation.average,
    );
    File(
      'assets/branding/${entry.key}',
    ).writeAsBytesSync(img.encodePng(resized));
  }
}
