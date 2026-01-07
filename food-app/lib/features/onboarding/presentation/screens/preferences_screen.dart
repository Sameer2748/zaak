import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zaak_app/core/services/contacts_service.dart';
import 'package:zaak_app/core/services/location_service.dart';
import '../../../auth/data/repositories/auth_repository_impl.dart';
import '../../../main/presentation/screens/main_screen.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  final List<String> _foodPreferences = [
    'Italian', 'Indian', 'Healthy', 'Middle Eastern', 'Protein', 'Asian'
  ];
  
  final List<String> _restaurantTypes = [
    'Luxury Dining', 'Street Food', 'Quick Service Restaurant'
  ];
  
  final Set<String> _selectedFood = {'Italian', 'Indian'};
  final Set<String> _selectedRestaurants = {'Luxury Dining', 'Street Food'};
  bool _isLoading = false;

  Future<void> _savePreferences() async {
    setState(() => _isLoading = true);
    try {
      // 1. Request Location Permission (Sequential as per user request)
      await LocationService.requestPermission();
      
      // 2. Request Contact Permission
      final contactsGranted = await ContactsService.requestPermission();
      if (contactsGranted) {
        final contacts = await ContactsService.getNormalizedContacts();
        if (contacts.isNotEmpty && mounted) {
          await context.read<AuthRepository>().syncContacts(contacts);
        }
      }

      // 3. Save Preferences
      await context.read<AuthRepository>().updatePreferences(
        _selectedFood.toList(),
        _selectedRestaurants.toList(),
      );
      
      if (mounted) {
        _navigateToMain();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _navigateToMain() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const MainScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   const Text(
                    'ZAAK',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.24,
                      fontFamily: 'ClashDisplay', // Fallback to bold if not available
                    ),
                  ),
                  GestureDetector(
                    onTap: _navigateToMain,
                    child: const Text(
                      'Skip',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              const Text(
                'Let us Customize Experience\nfor You?',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 40),
              
              // Food Preferences Section
              const Text(
                'What are your Food Preferences?',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _foodPreferences.map((tag) => _buildTag(tag, _selectedFood)).toList(),
              ),
              
              const SizedBox(height: 40),
              
              // Restaurant Types Section
              const Text(
                'What Type of Restaurants Do you prefer',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _restaurantTypes.map((tag) => _buildTag(tag, _selectedRestaurants)).toList(),
              ),
              
              const Spacer(),
              
              // Submit Button
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _savePreferences,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: _isLoading 
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Submit',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTag(String tag, Set<String> selectionSet) {
    final isSelected = selectionSet.contains(tag);
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) {
            selectionSet.remove(tag);
          } else {
            selectionSet.add(tag);
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.black12,
            width: 1,
          ),
        ),
        child: Text(
          tag,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
