import 'package:flutter/material.dart';
import 'package:pulsepages/theme.dart';

/// Big comic letters with an outline, like a sticker.
class StickerText extends StatelessWidget {
  final String text;
  final double size;
  final Color color;

  /// Adds the white edge and the shadow of a cut-out sticker.
  final bool isCutOut;

  const StickerText(
    this.text, {
    super.key,
    required this.size,
    this.color = AppColors.yellow,
    this.isCutOut = true,
  });

  @override
  Widget build(BuildContext context) {
    // These letters are already large.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2);
    final outline = size * 0.18;
    final style = TextStyle(
      fontFamily: comicFont,
      fontSize: size,
      height: 1.05,
      letterSpacing: size * 0.012,
    );

    // The outlines are the same text below the real one, drawn with thicker
    // lines.
    Widget line(double width, Color color, {double blur = 0}) =>
        ExcludeSemantics(
          child: RichText(
            textScaler: scaler,
            text: TextSpan(
              text: text,
              style: style.copyWith(
                foreground:
                    Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeJoin = StrokeJoin.round
                      ..strokeWidth = width
                      ..color = color
                      ..maskFilter =
                          blur == 0
                              ? null
                              : MaskFilter.blur(BlurStyle.normal, blur),
              ),
            ),
          ),
        );

    return Padding(
      padding: EdgeInsets.all(isCutOut ? outline : outline / 2),
      child: Stack(
        children: [
          if (isCutOut) ...[
            Transform.translate(
              offset: const Offset(0, 4),
              child: line(outline * 2.2, Colors.black38, blur: 3),
            ),
            line(outline * 2.2, Colors.white),
          ],
          line(outline, AppColors.ink),
          Text(text, textScaler: scaler, style: style.copyWith(color: color)),
        ],
      ),
    );
  }
}
