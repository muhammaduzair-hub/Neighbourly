import 'package:flutter/material.dart';

/// App-wide UI state shared across screens. Replaced by repositories/providers
/// when Supabase is wired in (docs/ARCHITECTURE.md).

/// Light by default, as in the prototype. The header toggle flips it.
final themeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

/// Discovery radius in km. Set in onboarding and the radius sheet; filters the feed.
final radiusKm = ValueNotifier<int>(5);
