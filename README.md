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

## Flutter Web API

The web build uses `http://localhost:8000/api/v1` by default. Override it for
another backend when running or building:

```sh
flutter run -d chrome --dart-define=API_BASE_URL=https://api.example.com/api/v1
flutter build web --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

The API server must allow the web app's origin through CORS. Data for the
Posyandu dashboard is loaded from the dashboard, children, examinations,
schedule, immunization, and reports API endpoints.
