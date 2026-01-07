import 'package:equatable/equatable.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../explore/data/models/post_model.dart';
import '../../../explore/data/models/restaurant_model.dart';

abstract class ProfileEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class FetchProfileRequested extends ProfileEvent {}

class UpdateProfileRequested extends ProfileEvent {
  final Map<String, dynamic> profileData;
  UpdateProfileRequested(this.profileData);

  @override
  List<Object?> get props => [profileData];
}

abstract class ProfileState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ProfileInitial extends ProfileState {}
class ProfileLoading extends ProfileState {}
class ProfileSuccess extends ProfileState {
  final User user;
  final List<Post> posts; // User's own posts
  final List<Post> favoritePosts;
  final List<Restaurant> favoriteRestaurants;

  ProfileSuccess({
    required this.user,
    required this.posts,
    required this.favoritePosts,
    required this.favoriteRestaurants,
  });

  @override
  List<Object?> get props => [user, posts, favoritePosts, favoriteRestaurants];
}
class ProfileFailure extends ProfileState {
  final String message;
  ProfileFailure(this.message);

  @override
  List<Object?> get props => [message];
}
