import 'dart:ui';

import 'package:flutter/material.dart';

class MyColors {
  final Color bg = Color(0xFFF7F7F7);
  final Color lightGrey = Color(0xFFE4E3DF);
  final Color darkbg = Color(0xFF000000);
  final Color darkCard = Color(0xFF1E1E1E);
  final Color orange = Color(0xFFE8743B);
  final Color blue = Colors.lightBlueAccent;

  bool isDark(BuildContext context) {
    if (Brightness == Brightness.light) return false;
    if (Brightness == Brightness.dark) return true;
    return MediaQuery.platformBrightnessOf(context) == Brightness.dark;
  }
}
