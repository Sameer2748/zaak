import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String id;
  final String phoneNumber;
  final String? name;
  final String? email;
  final String? profileImageUrl;
  final String badge;

  const User({
    required this.id,
    required this.phoneNumber,
    this.name,
    this.email,
    this.profileImageUrl,
    this.badge = 'Food Explorer',
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id']?.toString() ?? '',
      phoneNumber: (json['phone_number'] ?? json['phoneNumber'])?.toString() ?? '',
      name: json['name']?.toString(),
      email: json['email']?.toString(),
      profileImageUrl: (json['profile_image_url'] ?? json['profileImageUrl'])?.toString(),
      badge: json['badge']?.toString() ?? 'Food Explorer',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone_number': phoneNumber,
      'name': name,
      'email': email,
      'profile_image_url': profileImageUrl,
      'badge': badge,
    };
  }

  @override
  List<Object?> get props => [id, phoneNumber, name, email, profileImageUrl, badge];
}
