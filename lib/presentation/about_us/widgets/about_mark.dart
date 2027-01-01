import 'package:flutter/material.dart';

/// The Mushaf of the app's logo, in one colour, without the crescent and star
/// above it and without the frame around them.
///
/// It is cut out of the logo until the confirmed icon file is in the app.
class AboutMark extends StatelessWidget {
  const AboutMark({super.key, required this.color, this.width = 120});

  static const String asset = 'assets/images/logoz/logo.png';

  /// The side of the square logo, in its own pixels.
  static const double logoSide = 500;

  /// Where the Mushaf stands in the logo, in its own pixels.
  static const Rect area = Rect.fromLTRB(130, 204, 370, 360);

  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    // The app's name stands beside it: the picture adds nothing to say.
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: width * area.height / area.width,
        child: FittedBox(
          child: SizedBox(
            width: area.width,
            height: area.height,
            // The logo reads the same in Arabic and English.
            child: Stack(
              textDirection: TextDirection.ltr,
              children: [
                Positioned(
                  left: -area.left,
                  top: -area.top,
                  width: logoSide,
                  height: logoSide,
                  child: Image.asset(
                    asset,
                    color: color,
                    colorBlendMode: BlendMode.srcIn,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
