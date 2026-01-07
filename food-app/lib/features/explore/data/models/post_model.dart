import 'package:equatable/equatable.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../explore/data/models/restaurant_model.dart';
import 'comment_model.dart';

class Post extends Equatable {
  final String id;
  final String? dishName;
  final String imageUrl;
  final int? rating;
  final String? review;
  final String? category;
  final List<String>? tags;
  final User? user;
  final Restaurant? restaurant;
  final List<Comment>? comments;
  final bool isFavorite;
  final DateTime createdAt;

  const Post({
    required this.id,
    this.dishName,
    required this.imageUrl,
    this.rating,
    this.review,
    this.category,
    this.tags,
    this.user,
    this.restaurant,
    this.comments,
    this.isFavorite = false,
    required this.createdAt,
  });

  Post copyWith({
    String? id,
    String? dishName,
    String? imageUrl,
    int? rating,
    String? review,
    String? category,
    List<String>? tags,
    User? user,
    Restaurant? restaurant,
    List<Comment>? comments,
    bool? isFavorite,
    DateTime? createdAt,
  }) {
    return Post(
      id: id ?? this.id,
      dishName: dishName ?? this.dishName,
      imageUrl: imageUrl ?? this.imageUrl,
      rating: rating ?? this.rating,
      review: review ?? this.review,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      user: user ?? this.user,
      restaurant: restaurant ?? this.restaurant,
      comments: comments ?? this.comments,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: json['id']?.toString() ?? '',
      dishName: json['dish_name']?.toString() ?? json['dishName']?.toString(),
      imageUrl: json['image_url']?.toString() ?? json['imageUrl']?.toString() ?? '',
      rating: json['rating'] != null ? int.tryParse(json['rating'].toString()) : null,
      review: json['review']?.toString(),
      category: json['category']?.toString(),
      tags: json['tags'] != null ? List<String>.from(json['tags']) : null,
      user: json['user'] != null ? User.fromJson(json['user']) : null,
      restaurant: json['restaurant'] != null ? Restaurant.fromJson(json['restaurant']) : null,
      comments: json['comments'] != null
          ? (json['comments'] as List).map((c) => Comment.fromJson(c)).toList()
          : null,
      isFavorite: json['isFavorite'] ?? (json['favoritedBy'] != null && (json['favoritedBy'] as List).isNotEmpty),
      createdAt: json['created_at'] != null || json['createdAt'] != null
          ? DateTime.parse(json['created_at'] ?? json['createdAt'])
          : DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, dishName, imageUrl, rating, review, category, tags, user, restaurant, comments, isFavorite, createdAt];
}
