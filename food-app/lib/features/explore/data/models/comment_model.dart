import 'package:equatable/equatable.dart';
import '../../../auth/data/models/user_model.dart';

class Comment extends Equatable {
  final String id;
  final String content;
  final String userId;
  final User? user;
  final String postId;
  final DateTime createdAt;

  const Comment({
    required this.id,
    required this.content,
    required this.userId,
    this.user,
    required this.postId,
    required this.createdAt,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? json['userId']?.toString() ?? '',
      user: json['user'] != null ? User.fromJson(json['user']) : null,
      postId: json['post_id']?.toString() ?? json['postId']?.toString() ?? '',
      createdAt: json['created_at'] != null || json['createdAt'] != null
          ? DateTime.parse(json['created_at'] ?? json['createdAt'])
          : DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, content, userId, user, postId, createdAt];
}
