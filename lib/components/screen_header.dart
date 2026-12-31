import 'package:flutter/material.dart';
import 'package:pulsepages/theme.dart';

/// The title at the top of each tab, with an optional button or picture.
class ScreenHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;

  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 20, 12),
      child: SizedBox(
        width: double.infinity,
        // With large text, the button goes below the title.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 30,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 22 / 15,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
            if (action != null) action!,
          ],
        ),
      ),
    );
  }
}
