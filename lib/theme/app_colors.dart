// Ekstensi BuildContext untuk mengambil warna tema dan warna permukaan aplikasi.
import 'package:flutter/material.dart';

extension AppColors on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  Color get appSurface => Theme.of(this).colorScheme.surface;

  Color get appText => Theme.of(this).colorScheme.onSurface;

  Color get appPrimary => Theme.of(this).colorScheme.primary;

  Color get appMutedText => Theme.of(this).colorScheme.onSurfaceVariant;

  Color get appBorder => Theme.of(this).colorScheme.outlineVariant;

  Color get appAccentBorder =>
      isDarkMode ? const Color(0xFF3D6552) : const Color(0xFFCCE2D6);

  Color get appSoftSurface =>
      isDarkMode ? const Color(0xFF202A25) : const Color(0xFFF2F6F2);

  Color get appAccentSurface =>
      isDarkMode ? const Color(0xFF20372D) : const Color(0xFFE3F1E9);

  Color get appAlternateSurface =>
      isDarkMode ? const Color(0xFF26312B) : const Color(0xFFF1F3EF);
}
