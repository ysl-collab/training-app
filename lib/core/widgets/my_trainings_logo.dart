import 'package:flutter/material.dart';

class MyTrainingsLogo extends StatelessWidget {
  final double size;
  final bool isHorizontal;
  final bool showSubtitle;

  const MyTrainingsLogo({
    super.key,
    this.size = 36,
    this.isHorizontal = true,
    this.showSubtitle = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final emblem = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isDark ? Colors.white : Colors.black,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Center(
        child: Icon(
          Icons.bolt_rounded,
          color: isDark ? Colors.black : Colors.white,
          size: size * 0.62,
        ),
      ),
    );

    final title = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: isHorizontal ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'МОИ ',
              style: TextStyle(
                fontSize: size * 0.52,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : Colors.black,
                letterSpacing: -0.6,
              ),
            ),
            Text(
              'ТРЕНИРОВКИ',
              style: TextStyle(
                fontSize: size * 0.52,
                fontWeight: FontWeight.w400,
                color: isDark ? const Color(0xFF8E8E93) : const Color(0xFF636366),
                letterSpacing: -0.6,
              ),
            ),
          ],
        ),
        if (showSubtitle)
          Text(
            'ФИТНЕС & ПЕРСОНАЛЬНЫЙ ТРЕНИНГ',
            style: TextStyle(
              fontSize: size * 0.2,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF8E8E93),
              letterSpacing: 1.2,
            ),
          ),
      ],
    );

    if (isHorizontal) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          emblem,
          SizedBox(width: size * 0.35),
          title,
        ],
      );
    } else {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          emblem,
          SizedBox(height: size * 0.35),
          title,
        ],
      );
    }
  }
}
