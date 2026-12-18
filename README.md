# sipanda_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Backend API

The app and web build use `https://posyandu-in.cicd.my.id/api/v1` by default.
Override it for a local backend when running or building:

```sh
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000/api/v1
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
flutter build apk --release --split-per-abi --dart-define=API_BASE_URL=https://posyandu-in.cicd.my.id/api/v1
flutter build web --dart-define=API_BASE_URL=https://posyandu-in.cicd.my.id/api/v1
```

The API server must allow the web app's origin through CORS. Data for the
Posyandu dashboard is loaded from the dashboard, children, examinations,
schedule, immunization, and reports API endpoints.
