import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zaak_app/features/explore/presentation/bloc/restaurant_detail_state.dart';
import 'package:zaak_app/features/explore/data/repositories/restaurant_repository_impl.dart';

class RestaurantDetailBloc extends Bloc<RestaurantDetailEvent, RestaurantDetailState> {
  final RestaurantRepository restaurantRepository;

  RestaurantDetailBloc(this.restaurantRepository) : super(RestaurantDetailInitial()) {
    on<FetchRestaurantDetailRequested>(_onFetchRestaurantDetailRequested);
    on<ToggleRestaurantFavoriteRequested>(_onToggleRestaurantFavoriteRequested);
  }

  Future<void> _onFetchRestaurantDetailRequested(FetchRestaurantDetailRequested event, Emitter<RestaurantDetailState> emit) async {
    emit(RestaurantDetailLoading());
    try {
      final restaurant = await restaurantRepository.getRestaurantDetails(event.restaurantId);
      emit(RestaurantDetailSuccess(restaurant: restaurant));
    } catch (e) {
      emit(RestaurantDetailFailure(e.toString()));
    }
  }

  Future<void> _onToggleRestaurantFavoriteRequested(ToggleRestaurantFavoriteRequested event, Emitter<RestaurantDetailState> emit) async {
    final currentState = state;
    if (currentState is RestaurantDetailSuccess) {
      final wasFavorited = currentState.restaurant.isFavorite;
      // Optimistic UI update
      final updatedRestaurant = currentState.restaurant.copyWith(isFavorite: !wasFavorited);
      emit(currentState.copyWith(restaurant: updatedRestaurant, message: null, messageType: null));

      try {
        final isFavorited = await restaurantRepository.toggleFavoriteRestaurant(event.restaurantId);
        
        // Emit success message
        final successMessage = isFavorited ? 'Restaurant added to favorites! ❤️' : 'Restaurant removed from favorites';
        emit(currentState.copyWith(
          restaurant: updatedRestaurant.copyWith(isFavorite: isFavorited),
          message: successMessage,
          messageType: 'success',
        ));
        
        // Clear message
        await Future.delayed(const Duration(milliseconds: 100));
        emit(currentState.copyWith(
          restaurant: updatedRestaurant.copyWith(isFavorite: isFavorited),
          message: null,
          messageType: null,
        ));
      } catch (e) {
        // Revert on error
        emit(currentState.copyWith(
          restaurant: currentState.restaurant,
          message: 'Failed to update favorite. Please try again.',
          messageType: 'error',
        ));
        
        // Clear error message
        await Future.delayed(const Duration(milliseconds: 100));
        emit(currentState.copyWith(
          restaurant: currentState.restaurant,
          message: null,
          messageType: null,
        ));
      }
    }
  }
}
