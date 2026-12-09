import 'package:flutter/services.dart';

/// Safe haptic feedback helpers across mobile & desktop targets.
class AppHaptics {
  AppHaptics._();

  static void selection() {
    HapticFeedback.selectionClick();
  }

  static void light() {
    HapticFeedback.lightImpact();
  }

  static void medium() {
    HapticFeedback.mediumImpact();
  }
}
