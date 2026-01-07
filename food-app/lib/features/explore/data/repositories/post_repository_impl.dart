import 'package:zaak_app/features/explore/data/models/post_model.dart';
import 'package:zaak_app/features/explore/data/models/comment_model.dart';
import 'package:zaak_app/core/network/api_client.dart';
import 'package:zaak_app/features/auth/data/repositories/auth_repository_impl.dart';

abstract class PostRepository {
  Future<List<Post>> getPosts({double? lat, double? lng});
  Future<Post> getPostById(String id);
  Future<Post> createPost(Map<String, dynamic> postData);
  Future<Comment> addComment(String postId, String content);
  Future<List<Comment>> getComments(String postId);
  Future<bool> toggleFavoritePost(String postId);
  Future<List<Post>> getFriendPosts({double? lat, double? lng});
}

class PostRepositoryImpl implements PostRepository {
  final ApiClient apiClient;

  PostRepositoryImpl(this.apiClient);

  @override
  Future<List<Post>> getFriendPosts({double? lat, double? lng}) async {
    try {
      final response = await apiClient.dio.get(
        '/posts/friends',
        queryParameters: {
          if (lat != null) 'lat': lat,
          if (lng != null) 'lng': lng,
        },
      );
      final List data = response.data['posts'];
      return data.map((json) => Post.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch friends posts: $e');
    }
  }

  @override
  Future<List<Post>> getPosts({double? lat, double? lng}) async {
    try {
      final response = await apiClient.dio.get(
        '/posts',
        queryParameters: {
          if (lat != null) 'lat': lat,
          if (lng != null) 'lng': lng,
          'radius': 100, // Discovery radius
        },
      );
      final List data = response.data['posts'];
      return data.map((json) => Post.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch posts: $e');
    }
  }

  @override
  Future<Post> getPostById(String id) async {
    try {
      final response = await apiClient.dio.get('/posts/$id');
      return Post.fromJson(response.data['post']);
    } catch (e) {
      throw Exception('Failed to fetch post detail: $e');
    }
  }

  @override
  Future<Post> createPost(Map<String, dynamic> postData) async {
    try {
      final response = await apiClient.dio.post('/posts', data: postData);
      return Post.fromJson(response.data['post']);
    } catch (e) {
      throw Exception('Failed to create post: $e');
    }
  }

  @override
  Future<Comment> addComment(String postId, String content) async {
    try {
      final response = await apiClient.dio.post('/posts/$postId/comments', data: {'content': content});
      return Comment.fromJson(response.data['comment']);
    } catch (e) {
      throw Exception('Failed to add comment: $e');
    }
  }

  @override
  Future<List<Comment>> getComments(String postId) async {
    try {
      final response = await apiClient.dio.get('/posts/$postId/comments');
      final List data = response.data['comments'];
      return data.map((json) => Comment.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch comments: $e');
    }
  }

  @override
  Future<bool> toggleFavoritePost(String postId) async {
    try {
      final response = await apiClient.dio.post('/posts/$postId/favorite');
      return response.data['isFavorited'] ?? false;
    } catch (e) {
      throw Exception('Failed to toggle post favorite: $e');
    }
  }
}
