import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zaak_app/features/explore/data/models/restaurant_model.dart';
import 'package:zaak_app/features/profile/presentation/bloc/profile_state.dart';
import 'package:zaak_app/features/auth/data/models/user_model.dart';
import 'package:zaak_app/features/explore/data/models/post_model.dart';
import 'package:zaak_app/features/auth/data/repositories/auth_repository_impl.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final AuthRepository authRepository;

  ProfileBloc(this.authRepository) : super(ProfileInitial()) {
    on<FetchProfileRequested>(_onFetchProfileRequested);
    on<UpdateProfileRequested>(_onUpdateProfileRequested);
  }

  Future<void> _onFetchProfileRequested(FetchProfileRequested event, Emitter<ProfileState> emit) async {
    emit(ProfileLoading());
    try {
      final data = await authRepository.getMe();
      final userMap = data['user'] as Map<String, dynamic>;
      final user = User.fromJson(userMap);
      
      // Parse posts
      final posts = (userMap['posts'] as List?)
              ?.map((p) => Post.fromJson(p))
              .toList()?.cast<Post>() ?? <Post>[];
              
      // Parse favorite posts
      final favoritePosts = (userMap['favoritePosts'] as List?)
              ?.map((fp) => Post.fromJson(fp['post']))
              .toList()?.cast<Post>() ?? <Post>[];
              
      // Parse favorite restaurants
      final favoriteRestaurants = (userMap['favoriteRestaurants'] as List?)
              ?.map((fr) => Restaurant.fromJson(fr['restaurant']))
              .toList()?.cast<Restaurant>() ?? <Restaurant>[];

      emit(ProfileSuccess(
        user: user,
        posts: posts,
        favoritePosts: favoritePosts,
        favoriteRestaurants: favoriteRestaurants,
      ));
    } catch (e) {
      emit(ProfileFailure(e.toString()));
    }
  }

  Future<void> _onUpdateProfileRequested(UpdateProfileRequested event, Emitter<ProfileState> emit) async {
    final currentState = state;
    if (currentState is ProfileSuccess) {
      emit(ProfileLoading());
      try {
        await authRepository.updateProfile(event.profileData);
        add(FetchProfileRequested()); // Refresh data
      } catch (e) {
        emit(ProfileFailure(e.toString()));
      }
    }
  }
}
