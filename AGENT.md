# POSYANDU-IN MOBILE PROJECT INSTRUCTIONS

## 1. Project Overview

This is the Flutter mobile application for Posyandu-In.

The application provides access for:

- Orang Tua
- Kader
- Bidan

Technology:

- Flutter
- Dart
- Provider
- GoRouter
- Dio
- REST API

## 2. Architecture

The application uses feature-based folders.

Important folders:

- core/
- features/auth/
- features/dashboard/
- features/anak/
- features/pemeriksaan/
- features/imunisasi/
- features/jadwal/
- features/kms/
- features/notifikasi/
- features/profil_anak/
- router/

Follow the existing architecture.

Do not move files or restructure the application
without a clear reason.

## 3. Orang Tua Dashboard

Main screen:
features/dashboard/screens/dashboard_ortu_screen.dart

The main dashboard has:

- Beranda
- History
- Profil

Current features include:

- Child profile summary
- Latest examination measurements
- Upcoming Posyandu schedule
- Growth chart for weight and height
- Examination history
- Immunization history
- Child profile information
- Notifications

## 4. API Integration

Important files:

- core/constants/api_constants.dart
- core/network/api_client.dart
- features/\*/services/
- features/\*/providers/
- features/\*/models/

The current API base URL is configured in
api_constants.dart.

Do not change the production API URL casually.

Do not invent API endpoints or response fields.

Before modifying an API request:

1. Inspect the corresponding Laravel route.
2. Inspect its controller.
3. Inspect the response structure.
4. Update the Dart model if necessary.
5. Verify existing consumers.

## 5. UI Design Rules

Existing mobile colors:

- Primary blue: #0D6EFD
- Dark text: #1E293B
- Secondary text: #64748B
- Background: #F7F9FC
- Border: #E2E8F0
- White cards

Follow the current visual identity.

Avoid generic AI-generated interfaces:

- No unnecessary gradients.
- No excessive shadows.
- No oversized rounded containers.
- No decorative icons without purpose.
- No random colors.
- No inconsistent spacing.
- No unnecessary animations.
- No fabricated data.

Prioritize:

- Clear hierarchy.
- Readable typography.
- Consistent cards.
- Responsive layouts.
- Useful empty and error states.
- Good navigation behavior.

## 6. Development Rules

- Inspect before editing.
- Preserve existing Provider logic.
- Preserve GoRouter navigation.
- Preserve API response compatibility.
- Avoid unnecessary packages.
- Avoid large refactors for small UI tasks.
- Do not remove features without approval.

## 7. Verification

After modifying Flutter code, run:

dart format .
flutter analyze
flutter test

Report:

- Files changed.
- Features modified.
- API changes.
- Analysis results.
- Test results.
- Remaining issues.
