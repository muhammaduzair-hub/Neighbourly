import 'package:geolocator/geolocator.dart';

typedef Area = ({double lat, double lng});

/// Why the phone's area could not be read.
enum AreaProblem implements Exception { off, denied, notFound }

/// Reads the phone's approximate area. Tests replace it.
Future<Area> Function() readArea = _readArea;

Future<Area> _readArea() async {
  if (!await Geolocator.isLocationServiceEnabled()) throw AreaProblem.off;
  var allowed = await Geolocator.checkPermission();
  if (allowed == LocationPermission.denied) {
    allowed = await Geolocator.requestPermission();
  }
  if (allowed == LocationPermission.denied ||
      allowed == LocationPermission.deniedForever) {
    throw AreaProblem.denied;
  }
  try {
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return (lat: coarse(p.latitude), lng: coarse(p.longitude));
  } on Exception {
    throw AreaProblem.notFound;
  }
}

/// Three decimals, about 110 m. The exact position never leaves the phone.
double coarse(double degrees) => (degrees * 1000).round() / 1000;
