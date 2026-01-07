import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:permission_handler/permission_handler.dart';

class LocationService {
  static Future<bool> requestPermission() async {
    final status = await Permission.location.request();
    print('Location permission status: $status');
    return status.isGranted;
  }

  // Get current position
  static Future<Position?> getCurrentPosition() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('Location services are disabled, using Patna fallback');
        return _getPatnaPosition();
      }

      // Check permissions
      var status = await Permission.location.status;
      if (status.isDenied) {
        status = await Permission.location.request();
      }

      if (!status.isPermanentlyDenied && !status.isGranted) {
        print('Location permission not granted, requesting...');
        status = await Permission.location.request();
      }

      if (!status.isGranted) {
        print('Location permission not granted, using Patna fallback');
        return _getPatnaPosition();
      }

      print('Attempting to get current position...');
      
      try {
        final current = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 15),
        );
        print('Current position obtained: ${current.latitude}, ${current.longitude}');
        return current;
      } catch (e) {
        print('Current position timeout/error: $e');
        
        Position? lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) {
          print('Using last known position: ${lastKnown.latitude}, ${lastKnown.longitude}');
          return lastKnown;
        }
        
        print('No last known position available, using Patna fallback');
        return _getPatnaPosition();
      }
    } catch (e) {
      print('Error getting location, using Patna fallback: $e');
      return _getPatnaPosition();
    }
  }

  static Position _getPatnaPosition() {
    return Position(
      latitude: 25.5941,
      longitude: 85.1376,
      timestamp: DateTime.now(),
      accuracy: 0,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }

  // Get location name from coordinates
  static Future<String> getLocationName(double latitude, double longitude) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(latitude, longitude);
      
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        
        // Try to get locality (city) or subLocality
        String locationName = place.locality ?? place.subLocality ?? place.administrativeArea ?? 'Unknown Location';
        String country = place.country ?? '';
        
        return country.isNotEmpty ? '$locationName, $country' : locationName;
      }
      
      return 'Unknown Location';
    } catch (e) {
      print('Error getting location name: $e');
      return 'Unknown Location';
    }
  }

  // Get both position and name
  static Future<Map<String, dynamic>?> getCurrentLocationWithName() async {
    final position = await getCurrentPosition();
    if (position == null) return null;

    final locationName = await getLocationName(position.latitude, position.longitude);

    return {
      'latitude': position.latitude,
      'longitude': position.longitude,
      'locationName': locationName,
    };
  }
}
