import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import 'package:zaak_app/core/services/location_service.dart';
import '../../../../shared/widgets/food_feed_card.dart';
import '../../../post/presentation/screens/post_detail_screen.dart';
import 'restaurant_search_screen.dart';
import '../../data/models/post_model.dart';
import '../bloc/explore_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import 'package:zaak_app/core/services/contacts_service.dart';
import '../../../../features/auth/data/repositories/auth_repository_impl.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  int _selectedTabIndex = 0;
  String _locationName = 'Getting location...';
  String _locationCity = '';

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    // Request location permission first
    final locationStatus = await Permission.location.status;
    if (!locationStatus.isGranted) {
      print('Location permission not granted, requesting...');
      await LocationService.requestPermission();
    }
    
    // Fetch location and sync contacts
    final position = await _fetchCurrentLocationIfGranted();
    await _syncContactsIfGranted();

    // Trigger post fetch with location if available
    if (mounted) {
      context.read<ExploreBloc>().add(FetchPostsRequested(
        lat: position?.latitude,
        lng: position?.longitude,
      ));
    }
  }

  Future<void> _syncContactsIfGranted() async {
    try {
      // Fetch current contacts from device
      final contacts = await ContactsService.getNormalizedContacts();
      print('Found ${contacts.length} contacts to sync');
      
      if (contacts.isNotEmpty && mounted) {
        final authRepo = context.read<AuthRepository>();
        await authRepo.syncContacts(contacts);
        print('Contacts synced successfully to database');
      } else {
        print('No contacts found to sync');
      }
    } catch (e) {
      print('Contacts sync failed: $e');
    }
  }

  Future<Position?> _fetchCurrentLocationIfGranted() async {
    // Check permission status without requesting
    final status = await Permission.location.status;
    if (!status.isGranted) {
      print('Location permission not granted, skipping location fetch');
      if (mounted) {
        setState(() {
          _locationName = 'Location unavailable';
          _locationCity = 'Unknown';
        });
      }
      return null;
    }
    
    final locationData = await LocationService.getCurrentLocationWithName();
    if (locationData != null && mounted) {
      setState(() {
        final fullLocation = locationData['locationName'] as String;
        // Split location name (e.g., "Al Khobar, Saudi Arabia")
        final parts = fullLocation.split(', ');
        _locationCity = parts.isNotEmpty ? parts[0] : fullLocation;
        _locationName = fullLocation;
      });
      // Extract coordinates from the map
      return Position(
        latitude: locationData['latitude'],
        longitude: locationData['longitude'],
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
    } else if (mounted) {
      setState(() {
        _locationName = 'Location unavailable';
        _locationCity = 'Unknown';
      });
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            // Grid content (behind header)
            BlocBuilder<ExploreBloc, ExploreState>(
              builder: (context, state) {
                print('ExploreBloc state: $state'); // Debug
                if (state is ExploreLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (state is ExploreSuccess) {
                  print('Posts count: ${state.posts.length}'); // Debug
                  return _buildExploreGrid(state.posts, isFriends: _selectedTabIndex == 1);
                } else if (state is ExploreFailure) {
                  print('Explore error: ${state.message}'); // Debug
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(state.message, style: const TextStyle(color: Colors.red)),
                      ],
                    ),
                  );
                }
                print('ExploreBloc initial state'); // Debug
                return const Center(child: CircularProgressIndicator());
              },
            ),

            // Floating header with gradient (on top)
            _buildFloatingHeader(),
          ],
        ),
      ),
    );
  }

  // Old Stack-based build (not working)
  Widget _buildOriginal(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        children: [
          // 1. Background Grid (Full Bleed)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: Colors.blue.withOpacity(0.1), // Debug: should see light blue
              child: BlocBuilder<ExploreBloc, ExploreState>(
              builder: (context, state) {
                print('ExploreBloc state: $state'); // Debug
                if (state is ExploreLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (state is ExploreSuccess) {
                  print('Posts count: ${state.posts.length}'); // Debug
                  return Container(
                    color: Colors.green.withOpacity(0.2), // Debug: should see light green
                    child: _selectedTabIndex == 0
                        ? _buildExploreGrid(state.posts)
                        : _buildExploreGrid([], isFriends: true),
                  );
                } else if (state is ExploreFailure) {
                  print('Explore error: ${state.message}'); // Debug
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(state.message, style: const TextStyle(color: Colors.red)),
                      ],
                    ),
                  );
                }
                print('ExploreBloc initial state'); // Debug
                return const Center(child: CircularProgressIndicator());
              },
            ),
            ),
          ),

          // 2. Floating Header Overlay
          _buildFloatingHeader(),

          // 3. Tab Selectors Overlay (Translucent Pill)
          _buildFloatingTabs(),
        ],
      ),
    );
  }

  Widget _buildFloatingHeader() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 10,
          bottom: 20,
          left: 20,
          right: 20,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              Colors.white.withOpacity(0.95),
              Colors.white.withOpacity(0.6),
              Colors.white.withOpacity(0.0),
            ],
            stops: const [0.0, 0.4, 0.7, 1.0],
          ),
        ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Location section (no background)
          Expanded(
            child: Row(
              children: [
                const Icon(Icons.location_on, color: Colors.black, size: 22),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _locationCity.isEmpty ? 'Getting location...' : _locationCity,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: Colors.black,
                        ),
                      ),
                      Text(
                        _locationName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Glassmorphic tab switcher
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.3),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: Colors.white.withOpacity(0.5),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                _buildTabButton('Near You', 0),
                const SizedBox(width: 4),
                _buildTabButton('🍔 Friends', 1),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildTabButton(String label, int index) {
    final isSelected = _selectedTabIndex == index;
    
    return GestureDetector(
      onTap: () async {
        if (_selectedTabIndex == index) return;
        
        if (index == 1) {
          // Check for contact permission
          final granted = await ContactsService.requestPermission();
          if (!granted) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Contact permission is required to see friends\' posts')),
              );
            }
            return;
          }
          
          // Always sync contacts when switching to Friends tab to catch new contacts
          print('Syncing contacts before fetching friend posts...');
          await _syncContactsIfGranted();
        }

        setState(() {
          _selectedTabIndex = index;
        });

        // Get current location if possible
        final position = await LocationService.getCurrentPosition();

        if (index == 0) {
          context.read<ExploreBloc>().add(FetchPostsRequested(
            lat: position?.latitude,
            lng: position?.longitude,
          ));
        } else {
          // Fetch friend posts after contact sync is complete
          context.read<ExploreBloc>().add(FetchFriendPostsRequested(
            lat: position?.latitude,
            lng: position?.longitude,
          ));
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? Colors.black : Colors.black54,
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingTabs() {
    // This method is no longer needed as tabs are integrated into the header
    return const SizedBox.shrink();
  }

  Widget _buildExploreGrid(List<Post> posts, {bool isFriends = false}) {
    if (posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isFriends ? Icons.people_outline : Icons.restaurant_menu_outlined, 
              size: 64, 
              color: AppColors.lightGrey.withOpacity(0.5)
            ),
            const SizedBox(height: 16),
            Text(
              isFriends ? 'No friend posts yet!' : 'No posts found!', 
              style: AppTextStyles.bodyLarge
            ),
          ],
        ),
      );
    }
    
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 100, 16, 120),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.708,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        return FoodFeedCard(
          imageUrl: post.imageUrl,
          dishName: post.dishName ?? 'Unknown',
          restaurantName: post.restaurant?.name ?? 'Unknown',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PostDetailScreen(post: post),
              ),
            );
          },
        );
      },
    );
  }
}
