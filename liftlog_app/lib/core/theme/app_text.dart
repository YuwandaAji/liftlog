import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppText {
  static TextStyle head(BuildContext c, double size,
          {Color color = Colors.white, double letterSpacing = 0.5}) =>
      (Theme.of(c).textTheme.displayMedium ?? const TextStyle()).copyWith(
        fontSize: size,
        color: color,
        fontWeight: FontWeight.w700,
        letterSpacing: letterSpacing,
        height: 1.05,
      );

  static TextStyle body(BuildContext c, double size,
          {Color color = Colors.white, FontWeight weight = FontWeight.w400, double? height}) =>
      (Theme.of(c).textTheme.bodyMedium ?? const TextStyle())
          .copyWith(fontSize: size, color: color, fontWeight: weight, height: height);

  static TextStyle label(BuildContext c, {Color? color}) =>
      body(c, 10.5, color: color ?? AppColors.textSecondary, weight: FontWeight.w700)
          .copyWith(letterSpacing: 1.2);
}