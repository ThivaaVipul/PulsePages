import 'package:flutter/material.dart';
import 'package:pulsepages/theme.dart';

class Navbar extends StatelessWidget {
  static const _labels = ['Today', 'Journal', 'Profile'];

  final int currentIndex;
  final ValueChanged<int> onTap;

  const Navbar({super.key, required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.charcoal,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final (index, label) in _labels.indexed)
              Expanded(
                child: Semantics(
                  selected: index == currentIndex,
                  button: true,
                  child: InkWell(
                    onTap: () => onTap(index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 15,
                          fontWeight:
                              index == currentIndex
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                          color:
                              index == currentIndex
                                  ? AppColors.cream
                                  : AppColors.muted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
