import 'package:flutter/material.dart';

class AppColors {
  final bool dark;

  const AppColors._(this.dark);

  factory AppColors.of(BuildContext context) {
    return AppColors._(Theme.of(context).brightness == Brightness.dark);
  }

  Color get pageBg =>
      dark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

  Color get card => dark ? const Color(0xFF1E293B) : Colors.white;

  Color get text => dark ? Colors.white : const Color(0xFF0F172A);

  Color get muted =>
      dark ? const Color(0xFFCBD5E1) : const Color(0xFF64748B);

  Color get border =>
      dark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

  Color get input =>
      dark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

  Color get chip =>
      dark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
}