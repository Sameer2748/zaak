import 'package:zaak_app/features/explore/data/models/restaurant_model.dart';
import 'package:zaak_app/features/explore/data/models/post_model.dart';
import 'package:zaak_app/core/network/api_client.dart';

abstract class RestaurantRepository {
  Future<Restaurant> getRestaurantDetails(String id);
  Future<bool> toggleFavoriteRestaurant(String restaurantId);
  Future<List<Restaurant>> getNearbyRestaurants(double latitude, double longitude, {bool onlyWithPosts = true, int? radius});
}

class RestaurantRepositoryImpl implements RestaurantRepository {
  final ApiClient apiClient;

  RestaurantRepositoryImpl(this.apiClient);

  @override
  Future<Restaurant> getRestaurantDetails(String id) async {
    try {
      final response = await apiClient.dio.get('/restaurants/$id');
      return Restaurant.fromJson(response.data['restaurant']);
    } catch (e) {
      throw Exception('Failed to fetch restaurant details: $e');
    }
  }

  @override
  Future<bool> toggleFavoriteRestaurant(String restaurantId) async {
    try {
      final response = await apiClient.dio.post('/restaurants/$restaurantId/favorite');
      return response.data['isFavorited'] ?? false;
    } catch (e) {
      throw Exception('Failed to toggle restaurant favorite: $e');
    }
  }

  @override
  Future<List<Restaurant>> getNearbyRestaurants(double latitude, double longitude, {bool onlyWithPosts = true, int? radius}) async {
    try {
      final response = await apiClient.dio.get('/restaurants/nearby', queryParameters: {
        'lat': latitude,
        'lng': longitude,
        'radius': radius ?? 100, // Default to 100km if not specified
        'onlyWithPosts': onlyWithPosts.toString(),
      });
      final List data = response.data['restaurants'];
      return data.map((json) => Restaurant.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch nearby restaurants: $e');
    }
  }
}
