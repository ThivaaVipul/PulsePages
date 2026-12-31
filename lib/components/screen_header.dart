import 'package:flutter/material.dart';
import 'package:pulsepages/components/landing.dart';
import 'package:pulsepages/components/sticker_text.dart';

/// The title at the top of each tab, with an optional button.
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
      padding: const EdgeInsets.fromLTRB(12, 8, 14, 6),
      child: SizedBox(
        width: double.infinity,
        // With large text, the button goes below the title.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Landing(
                    lift: 0.25,
                    // The old page has to leave first.
                    delay: const Duration(milliseconds: 120),
                    child: StickerText(title, size: 42),
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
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
