import 'package:dio/dio.dart';
import '../config/app_config.dart';

class GooglePlacesService {
  final Dio _dio = Dio();

  Future<List<Map<String, dynamic>>> searchPlaces(String query) async {
    if (query.isEmpty) return [];

    try {
      final response = await _dio.get(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json',
        queryParameters: {
          'input': query,
          'key': AppConfig.googleMapsApiKey,
          'types': 'establishment',
        },
      );

      if (response.data['status'] == 'OK') {
        return List<Map<String, dynamic>>.from(response.data['predictions']);
      }
      return [];
    } catch (e) {
      print('Error searching places: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getPlaceDetails(String placeId) async {
    try {
      final response = await _dio.get(
        'https://maps.googleapis.com/maps/api/place/details/json',
        queryParameters: {
          'place_id': placeId,
          'key': AppConfig.googleMapsApiKey,
          'fields': 'name,formatted_address,geometry,place_id,vicinity',
        },
      );

      if (response.data['status'] == 'OK') {
        final result = response.data['result'];
        return {
          'name': result['name'],
          'address': result['formatted_address'],
          'latitude': result['geometry']['location']['lat'],
          'longitude': result['geometry']['location']['lng'],
          'googlePlaceId': result['place_id'],
          'locationName': result['vicinity'],
        };
      }
      return null;
    } catch (e) {
      print('Error getting place details: $e');
      return null;
    }
  }
}
