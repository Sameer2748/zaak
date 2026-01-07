import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../../../../core/network/api_client.dart';
import '../../../explore/data/models/post_model.dart';

abstract class AuthRepository {
  Future<void> sendOtp(String email);
  Future<Map<String, dynamic>> verifyOtp(String email, String otp);
  Future<Map<String, dynamic>> getMe();
  Future<void> updatePreferences(List<String> foodPreferences, List<String> restaurantTypes);
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> profileData);
  Future<Map<String, dynamic>> getUploadPresignedUrl(String fileName, String contentType);
  Future<void> saveAuthSession(String token, User user);
  Future<Map<String, dynamic>?> getAuthSession();
  Future<void> clearAuthSession();
  Future<void> syncContacts(List<String> contacts);
}

class AuthRepositoryImpl implements AuthRepository {
  final ApiClient apiClient;
  final _secureStorage = const FlutterSecureStorage();
  static const String _userKey = 'zaak_user_data';
  static const String _tokenKey = 'zaak_auth_token';

  AuthRepositoryImpl(this.apiClient);

  @override
  Future<void> syncContacts(List<String> contacts) async {
    try {
      await apiClient.dio.post('/auth/sync-contacts', data: {
        'contacts': contacts,
      });
    } catch (e) {
      throw Exception('Failed to sync contacts: $e');
    }
  }

  @override
  Future<void> saveAuthSession(String token, User user) async {
    await _secureStorage.write(key: _tokenKey, value: token);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  @override
  Future<Map<String, dynamic>?> getAuthSession() async {
    final token = await _secureStorage.read(key: _tokenKey);
    if (token == null) return null;

    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_userKey);
    if (userJson == null) return null;

    try {
      final user = User.fromJson(jsonDecode(userJson));
      apiClient.setAuthToken(token);
      return {'token': token, 'user': user};
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> clearAuthSession() async {
    await _secureStorage.delete(key: _tokenKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    apiClient.clearAuthToken();
  }

  @override
  Future<void> updatePreferences(List<String> foodPreferences, List<String> restaurantTypes) async {
// ... existing code ...
    try {
      await apiClient.dio.post('/auth/preferences', data: {
        'foodPreferences': foodPreferences,
        'restaurantTypes': restaurantTypes,
      });
    } catch (e) {
      throw Exception('Failed to update preferences: $e');
    }
  }

  @override
  Future<void> sendOtp(String email) async {
    try {
      await apiClient.dio.post('/auth/send-email-otp', data: {'email': email});
    } catch (e) {
      throw Exception('Failed to send OTP: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> verifyOtp(String email, String otp) async {
    try {
      final response = await apiClient.dio.post('/auth/verify-email-otp', data: {
        'email': email,
        'otp': otp,
      });
      
      final data = response.data;
      final User user = User.fromJson(data['user']);
      final String token = data['token'];
      
      apiClient.setAuthToken(token);
      
      return {
        'user': user,
        'token': token,
        'isNewUser': data['isNewUser'] ?? false,
      };
    } catch (e) {
      throw Exception('Failed to verify OTP: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> profileData) async {
    try {
      final response = await apiClient.dio.put('/auth/profile', data: profileData);
      
      // Update local storage
      final User user = User.fromJson(response.data['user']);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userKey, jsonEncode(user.toJson()));
      
      return response.data;
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> getUploadPresignedUrl(String fileName, String contentType) async {
    try {
      final response = await apiClient.dio.get('/upload/presigned-url', queryParameters: {
        'fileName': fileName,
        'contentType': contentType,
      });
      return response.data;
    } catch (e) {
      throw Exception('Failed to get upload URL: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> getMe() async {
    try {
      final response = await apiClient.dio.get('/auth/me');
      return response.data;
    } catch (e) {
      throw Exception('Failed to fetch profile: $e');
    }
  }
}
