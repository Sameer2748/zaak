import 'package:equatable/equatable.dart';
import 'post_model.dart';

class Restaurant extends Equatable {
  final String id;
  final String name;
  final String? locationName;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? imageUrl;
  final String? logoUrl;
  final String? googleIcon;
  final double? rating;
  final int? userRatingsTotal;
  final List<Post>? posts;
  final bool isFavorite;

  const Restaurant({
    required this.id,
    required this.name,
    this.locationName,
    this.address,
    this.latitude,
    this.longitude,
    this.imageUrl,
    this.logoUrl,
    this.googleIcon,
    this.rating,
    this.userRatingsTotal,
    this.posts,
    this.isFavorite = false,
  });

  Restaurant copyWith({
    String? id,
    String? name,
    String? locationName,
    String? address,
    double? latitude,
    double? longitude,
    String? imageUrl,
    String? logoUrl,
    String? googleIcon,
    double? rating,
    int? userRatingsTotal,
    List<Post>? posts,
    bool? isFavorite,
  }) {
    return Restaurant(
      id: id ?? this.id,
      name: name ?? this.name,
      locationName: locationName ?? this.locationName,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      imageUrl: imageUrl ?? this.imageUrl,
      logoUrl: logoUrl ?? this.logoUrl,
      googleIcon: googleIcon ?? this.googleIcon,
      rating: rating ?? this.rating,
      userRatingsTotal: userRatingsTotal ?? this.userRatingsTotal,
      posts: posts ?? this.posts,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  factory Restaurant.fromJson(Map<String, dynamic> json) {
    return Restaurant(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown Restaurant',
      locationName: (json['location_name'] ?? json['locationName'])?.toString(),
      address: json['address']?.toString(),
      latitude: json['latitude'] != null ? double.tryParse(json['latitude'].toString()) : null,
      longitude: json['longitude'] != null ? double.tryParse(json['longitude'].toString()) : null,
      imageUrl: (json['image_url'] ?? json['imageUrl'] ?? json['photo_url'] ?? json['photoUrl'])?.toString(),
      logoUrl: (json['logo_url'] ?? json['logoUrl'] ?? json['photo_url'] ?? json['photoUrl'])?.toString(),
      googleIcon: (json['google_icon'] ?? json['googleIcon'])?.toString(),
      rating: json['rating'] != null ? double.tryParse(json['rating'].toString()) : null,
      userRatingsTotal: json['user_ratings_total'] ?? json['userRatingsTotal'],
      posts: json['posts'] != null
          ? (json['posts'] as List).map((p) => Post.fromJson(p)).toList()
          : null,
      isFavorite: json['isFavorite'] ?? (json['favoritedBy'] != null && (json['favoritedBy'] as List).isNotEmpty),
    );
  }

  @override
  List<Object?> get props => [id, name, locationName, address, latitude, longitude, imageUrl, logoUrl, googleIcon, rating, userRatingsTotal, posts, isFavorite];
}
