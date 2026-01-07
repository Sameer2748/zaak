import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:zaak_app/features/explore/data/models/post_model.dart';
import 'package:zaak_app/features/explore/data/repositories/post_repository_impl.dart';

// Events
abstract class ExploreEvent extends Equatable {
  const ExploreEvent();
  @override
  List<Object> get props => [];
}

class FetchPostsRequested extends ExploreEvent {
  final double? lat;
  final double? lng;
  const FetchPostsRequested({this.lat, this.lng});
  @override
  List<Object> get props => [lat ?? 0, lng ?? 0];
}

class FetchFriendPostsRequested extends ExploreEvent {
  final double? lat;
  final double? lng;
  const FetchFriendPostsRequested({this.lat, this.lng});
  @override
  List<Object> get props => [lat ?? 0, lng ?? 0];
}

// States
abstract class ExploreState extends Equatable {
  const ExploreState();
  @override
  List<Object> get props => [];
}

class ExploreInitial extends ExploreState {}
class ExploreLoading extends ExploreState {}
class ExploreSuccess extends ExploreState {
  final List<Post> posts;
  const ExploreSuccess(this.posts);
}
class ExploreFailure extends ExploreState {
  final String message;
  const ExploreFailure(this.message);
}

// BLoC
class ExploreBloc extends Bloc<ExploreEvent, ExploreState> {
  final PostRepository postRepository;

  ExploreBloc(this.postRepository) : super(ExploreInitial()) {
    on<FetchPostsRequested>((event, emit) async {
      emit(ExploreLoading());
      try {
        final posts = await postRepository.getPosts(lat: event.lat, lng: event.lng);
        emit(ExploreSuccess(posts));
      } catch (e) {
        emit(ExploreFailure(e.toString()));
      }
    });

    on<FetchFriendPostsRequested>((event, emit) async {
      print('Fetching friend posts...');
      emit(ExploreLoading());
      try {
        final posts = await postRepository.getFriendPosts(lat: event.lat, lng: event.lng);
        print('Fetched ${posts.length} friend posts');
        emit(ExploreSuccess(posts));
      } catch (e) {
        print('Error fetching friend posts: $e');
        emit(ExploreFailure(e.toString()));
      }
    });
  }
}
