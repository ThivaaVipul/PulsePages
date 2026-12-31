import 'package:flutter/material.dart';
import 'package:pulsepages/theme.dart';

/// A button with a hard shadow. The main one of a screen is yellow.
class ComicButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color textColor;
  final Widget? icon;

  const ComicButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.color = AppColors.paper,
    this.textColor = AppColors.ink,
    this.icon,
  });

  const ComicButton.main(
    this.label, {
    super.key,
    required this.onPressed,
    this.icon,
  }) : color = AppColors.yellow,
       textColor = AppColors.ink;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Room for the shadow.
      padding: const EdgeInsets.only(right: 3, bottom: 3),
      child: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: [
            if (onPressed != null)
              const BoxShadow(color: AppColors.ink, offset: Offset(3, 3)),
          ],
        ),
        child: FilledButton.icon(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: textColor,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: icon,
          label: Text(label, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
