import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:zaak_app/features/map/presentation/bloc/map_event.dart';
import 'package:zaak_app/features/map/presentation/bloc/map_state.dart';
import 'package:zaak_app/features/explore/data/repositories/restaurant_repository_impl.dart';
import 'package:zaak_app/core/services/location_service.dart';

class MapBloc extends Bloc<MapEvent, MapState> {
  final RestaurantRepository restaurantRepository;

  MapBloc(this.restaurantRepository) : super(MapInitial()) {
    on<LoadNearbyRestaurants>(_onLoadNearbyRestaurants);
    on<SearchRestaurants>(_onSearchRestaurants);
    on<UpdateMapPosition>(_onUpdateMapPosition);
    on<RequestLocationPermission>(_onRequestLocationPermission);
    on<GetCurrentLocation>(_onGetCurrentLocation);
  }

  Future<void> _onLoadNearbyRestaurants(LoadNearbyRestaurants event, Emitter<MapState> emit) async {
    emit(MapLoading());
    try {
      // For MAP, we want to see ALL nearby restaurants (even without posts)
      // and we use a larger radius for discovery unless specified.
      final restaurants = await restaurantRepository.getNearbyRestaurants(
        event.latitude,
        event.longitude,
        onlyWithPosts: false, // Show all results on map
        radius: 3000, // Explore globally on the map
      );
      
      emit(MapSuccess(
        allRestaurants: restaurants,
        filteredRestaurants: restaurants,
        latitude: event.latitude,
        longitude: event.longitude,
      ));
    } catch (e) {
      emit(MapFailure(e.toString()));
    }
  }

  Future<void> _onSearchRestaurants(SearchRestaurants event, Emitter<MapState> emit) async {
    if (state is MapSuccess) {
      final currentState = state as MapSuccess;
      
      if (event.query.isEmpty) {
        emit(currentState.copyWith(filteredRestaurants: currentState.allRestaurants));
        return;
      }

      // Filter from the ORIGINAL list to avoid vanishing results
      final filtered = currentState.allRestaurants.where((restaurant) {
        final nameMatch = restaurant.name.toLowerCase().contains(event.query.toLowerCase());
        final addressMatch = (restaurant.address ?? '').toLowerCase().contains(event.query.toLowerCase());
        return nameMatch || addressMatch;
      }).toList();
      
      emit(currentState.copyWith(filteredRestaurants: filtered));
    }
  }

  Future<void> _onUpdateMapPosition(UpdateMapPosition event, Emitter<MapState> emit) async {
    if (state is MapSuccess) {
      final currentState = state as MapSuccess;
      emit(currentState.copyWith(
        latitude: event.latitude,
        longitude: event.longitude,
        zoom: event.zoom,
      ));
      
      // Load restaurants for new position
      add(LoadNearbyRestaurants(
        latitude: event.latitude,
        longitude: event.longitude,
      ));
    }
  }

  Future<void> _onRequestLocationPermission(RequestLocationPermission event, Emitter<MapState> emit) async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        emit(const MapFailure('Location services are disabled. Please enable them in settings.'));
        return;
      }

      // Check current permission status
      LocationPermission permission = await Geolocator.checkPermission();
      
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          emit(const LocationPermissionDenied());
          return;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        emit(const MapFailure('Location permissions are permanently denied. Please enable them in settings.'));
        return;
      }

      // Permission granted, get current location
      add(const GetCurrentLocation());
    } catch (e) {
      emit(MapFailure('Permission error: ${e.toString()}'));
    }
  }

  Future<void> _onGetCurrentLocation(GetCurrentLocation event, Emitter<MapState> emit) async {
    try {
      final position = await LocationService.getCurrentPosition();
      
      if (position == null) {
        emit(const MapFailure('Failed to get current location. Please check location permissions.'));
        return;
      }
      
      add(LoadNearbyRestaurants(
        latitude: position.latitude,
        longitude: position.longitude,
      ));
    } catch (e) {
      emit(MapFailure('Failed to get current location: ${e.toString()}'));
    }
  }
}
