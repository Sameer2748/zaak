import 'package:equatable/equatable.dart';
import 'package:zaak_app/features/explore/data/models/restaurant_model.dart';

abstract class RestaurantDetailEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class FetchRestaurantDetailRequested extends RestaurantDetailEvent {
  final String restaurantId;
  FetchRestaurantDetailRequested(this.restaurantId);

  @override
  List<Object?> get props => [restaurantId];
}

class ToggleRestaurantFavoriteRequested extends RestaurantDetailEvent {
  final String restaurantId;
  ToggleRestaurantFavoriteRequested(this.restaurantId);

  @override
  List<Object?> get props => [restaurantId];
}

abstract class RestaurantDetailState extends Equatable {
  @override
  List<Object?> get props => [];
}

class RestaurantDetailInitial extends RestaurantDetailState {}
class RestaurantDetailLoading extends RestaurantDetailState {}
class RestaurantDetailSuccess extends RestaurantDetailState {
  final Restaurant restaurant;
  final bool isTogglingFavorite;
  final String? message;
  final String? messageType;

  RestaurantDetailSuccess({
    required this.restaurant,
    this.isTogglingFavorite = false,
    this.message,
    this.messageType,
  });

  RestaurantDetailSuccess copyWith({
    Restaurant? restaurant,
    bool? isTogglingFavorite,
    String? message,
    String? messageType,
  }) {
    return RestaurantDetailSuccess(
      restaurant: restaurant ?? this.restaurant,
      isTogglingFavorite: isTogglingFavorite ?? this.isTogglingFavorite,
      message: message,
      messageType: messageType,
    );
  }

  @override
  List<Object?> get props => [restaurant, isTogglingFavorite, message, messageType];
}

class RestaurantDetailFailure extends RestaurantDetailState {
  final String message;
  RestaurantDetailFailure(this.message);

  @override
  List<Object?> get props => [message];
}
