/// Server address for the whole app, set at build time:
/// `flutter run --dart-define=MP_API_BASE_URL=https://your-server.example`
/// Release builds use HTTPS; the localhost default is for development only.
const String apiBaseUrl = String.fromEnvironment(
  'MP_API_BASE_URL',
  defaultValue: 'http://localhost:3000',
);
