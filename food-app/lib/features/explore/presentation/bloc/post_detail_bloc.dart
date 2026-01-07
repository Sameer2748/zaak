import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zaak_app/features/explore/presentation/bloc/post_detail_state.dart';
import 'package:zaak_app/features/explore/data/models/comment_model.dart';
import 'package:zaak_app/features/explore/data/models/post_model.dart';
import 'package:zaak_app/features/explore/data/repositories/post_repository_impl.dart';

class PostDetailBloc extends Bloc<PostDetailEvent, PostDetailState> {
  final PostRepository postRepository;

  PostDetailBloc(this.postRepository) : super(PostDetailInitial()) {
    on<FetchPostDetailRequested>(_onFetchPostDetailRequested);
    on<AddCommentRequested>(_onAddCommentRequested);
    on<TogglePostFavoriteRequested>(_onTogglePostFavoriteRequested);
  }

  Future<void> _onTogglePostFavoriteRequested(TogglePostFavoriteRequested event, Emitter<PostDetailState> emit) async {
    final currentState = state;
    if (currentState is PostDetailSuccess) {
      final wasFavorited = currentState.post.isFavorite;
      // Optimistic UI update
      final updatedPost = currentState.post.copyWith(isFavorite: !wasFavorited);
      emit(currentState.copyWith(post: updatedPost, message: null, messageType: null));

      try {
        final isFavorited = await postRepository.toggleFavoritePost(event.postId);
        
        // Emit success message
        final successMessage = isFavorited ? 'Added to favorites! ❤️' : 'Removed from favorites';
        emit(currentState.copyWith(
          post: updatedPost.copyWith(isFavorite: isFavorited),
          message: successMessage,
          messageType: 'success',
        ));
        
        // Clear message after a brief moment
        await Future.delayed(const Duration(milliseconds: 100));
        emit(currentState.copyWith(
          post: updatedPost.copyWith(isFavorite: isFavorited),
          message: null,
          messageType: null,
        ));
      } catch (e) {
        // Revert on error and show error message
        emit(currentState.copyWith(
          post: currentState.post,
          message: 'Failed to update favorite. Please try again.',
          messageType: 'error',
        ));
        
        // Clear error message
        await Future.delayed(const Duration(milliseconds: 100));
        emit(currentState.copyWith(
          post: currentState.post,
          message: null,
          messageType: null,
        ));
      }
    }
  }

  Future<void> _onFetchPostDetailRequested(FetchPostDetailRequested event, Emitter<PostDetailState> emit) async {
    emit(PostDetailLoading());
    try {
      final post = await postRepository.getPostById(event.postId);
      final comments = await postRepository.getComments(event.postId);
      emit(PostDetailSuccess(post: post, comments: comments));
    } catch (e) {
      emit(PostDetailFailure(e.toString()));
    }
  }

  Future<void> _onAddCommentRequested(AddCommentRequested event, Emitter<PostDetailState> emit) async {
    final currentState = state;
    if (currentState is PostDetailSuccess) {
      emit(currentState.copyWith(isAddingComment: true));
      try {
        final newComment = await postRepository.addComment(event.postId, event.content);
        final updatedComments = List<Comment>.from(currentState.comments)..insert(0, newComment);
        emit(currentState.copyWith(
          comments: updatedComments,
          isAddingComment: false,
        ));
      } catch (e) {
        emit(PostDetailFailure(e.toString()));
      }
    }
  }
}
