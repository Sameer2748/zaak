import 'package:equatable/equatable.dart';
import 'package:zaak_app/features/explore/data/models/post_model.dart';
import 'package:zaak_app/features/explore/data/models/comment_model.dart';

abstract class PostDetailEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class FetchPostDetailRequested extends PostDetailEvent {
  final String postId;
  FetchPostDetailRequested(this.postId);

  @override
  List<Object?> get props => [postId];
}

class AddCommentRequested extends PostDetailEvent {
  final String postId;
  final String content;
  AddCommentRequested(this.postId, this.content);

  @override
  List<Object?> get props => [postId, content];
}

class TogglePostFavoriteRequested extends PostDetailEvent {
  final String postId;
  TogglePostFavoriteRequested(this.postId);

  @override
  List<Object?> get props => [postId];
}

abstract class PostDetailState extends Equatable {
  @override
  List<Object?> get props => [];
}

class PostDetailInitial extends PostDetailState {}
class PostDetailLoading extends PostDetailState {}
class PostDetailSuccess extends PostDetailState {
  final Post post;
  final List<Comment> comments;
  final bool isAddingComment;
  final String? message; // For showing success/error messages
  final String? messageType; // 'success' or 'error'

  PostDetailSuccess({
    required this.post,
    required this.comments,
    this.isAddingComment = false,
    this.message,
    this.messageType,
  });

  PostDetailSuccess copyWith({
    Post? post,
    List<Comment>? comments,
    bool? isAddingComment,
    String? message,
    String? messageType,
  }) {
    return PostDetailSuccess(
      post: post ?? this.post,
      comments: comments ?? this.comments,
      isAddingComment: isAddingComment ?? this.isAddingComment,
      message: message,
      messageType: messageType,
    );
  }

  @override
  List<Object?> get props => [post, comments, isAddingComment, message, messageType];
}

class PostDetailFailure extends PostDetailState {
  final String message;
  PostDetailFailure(this.message);

  @override
  List<Object?> get props => [message];
}
