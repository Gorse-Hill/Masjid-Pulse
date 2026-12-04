import 'package:geolocator/geolocator.dart';

typedef LatLng = ({double lat, double lng});

/// Current position, or null when location is off or the person has not allowed it.
/// Android needs ACCESS_COARSE_LOCATION in AndroidManifest.xml and iOS needs
/// NSLocationWhenInUseUsageDescription in Info.plist.
Future<LatLng?> deviceLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) return null;
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
    return null;
  }
  final position = await Geolocator.getCurrentPosition();
  return (lat: position.latitude, lng: position.longitude);
}
