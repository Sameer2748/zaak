import 'package:equatable/equatable.dart';

abstract class MapEvent extends Equatable {
  const MapEvent();

  @override
  List<Object?> get props => [];
}

class LoadNearbyRestaurants extends MapEvent {
  final double latitude;
  final double longitude;
  final double radiusKm;

  const LoadNearbyRestaurants({
    required this.latitude,
    required this.longitude,
    this.radiusKm = 3000.0,
  });

  @override
  List<Object?> get props => [latitude, longitude, radiusKm];
}

class SearchRestaurants extends MapEvent {
  final String query;

  const SearchRestaurants(this.query);

  @override
  List<Object?> get props => [query];
}

class UpdateMapPosition extends MapEvent {
  final double latitude;
  final double longitude;
  final double zoom;

  const UpdateMapPosition({
    required this.latitude,
    required this.longitude,
    required this.zoom,
  });

  @override
  List<Object?> get props => [latitude, longitude, zoom];
}

class RequestLocationPermission extends MapEvent {
  const RequestLocationPermission();
}

class GetCurrentLocation extends MapEvent {
  const GetCurrentLocation();
}
