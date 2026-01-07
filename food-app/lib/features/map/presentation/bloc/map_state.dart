import 'package:equatable/equatable.dart';
import 'package:zaak_app/features/explore/data/models/restaurant_model.dart';

abstract class MapState extends Equatable {
  const MapState();

  @override
  List<Object?> get props => [];
}

class MapInitial extends MapState {}

class MapLoading extends MapState {}

class MapSuccess extends MapState {
  final List<Restaurant> allRestaurants;
  final List<Restaurant> filteredRestaurants;
  final double latitude;
  final double longitude;
  final double zoom;

  const MapSuccess({
    required this.allRestaurants,
    required this.filteredRestaurants,
    required this.latitude,
    required this.longitude,
    this.zoom = 14.0,
  });

  MapSuccess copyWith({
    List<Restaurant>? allRestaurants,
    List<Restaurant>? filteredRestaurants,
    double? latitude,
    double? longitude,
    double? zoom,
  }) {
    return MapSuccess(
      allRestaurants: allRestaurants ?? this.allRestaurants,
      filteredRestaurants: filteredRestaurants ?? this.filteredRestaurants,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      zoom: zoom ?? this.zoom,
    );
  }

  @override
  List<Object?> get props => [allRestaurants, filteredRestaurants, latitude, longitude, zoom];
}

class MapFailure extends MapState {
  final String message;

  const MapFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class LocationPermissionDenied extends MapState {
  const LocationPermissionDenied();
}
