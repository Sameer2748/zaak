import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_state.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../explore/data/models/post_model.dart';
import '../../../explore/data/models/restaurant_model.dart';
import '../../../post/presentation/screens/post_detail_screen.dart';
import 'package:zaak_app/features/explore/presentation/screens/restaurant_detail_screen.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _selectedSection = 0; // 0: Your Uploads, 1: Favourites
  int _selectedFavTab = 0; // 0: Food, 1: Restaurant

  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(FetchProfileRequested());
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        if (state is ProfileLoading) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (state is ProfileFailure) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Error: ${state.message}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<ProfileBloc>().add(FetchProfileRequested()),
                    child: const Text('Retry'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _handleLogout,
                    child: const Text('Logout & Sign In Again', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ),
          );
        }

        if (state is ProfileSuccess) {
          final user = state.user;
          final posts = state.posts;
          final favPosts = state.favoritePosts;
          final favRestaurants = state.favoriteRestaurants;

          return Scaffold(
            backgroundColor: AppColors.primary, // Orange background for the whole page (header part)
            body: Column(
              children: [
                _buildProfileHeader(user),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            if (_selectedSection == 1) _buildFavSubTabs(),
                            const SizedBox(height: 16),
                            _buildGridContent(posts, favPosts, favRestaurants),
                            const SizedBox(height: 120), // Support for bottom nav
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return const Scaffold();
      },
    );
  }

  Widget _buildProfileHeader(User user) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 20, 24, 30), // Reduced bottom padding
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.5), width: 1),
                ),
                child: ClipOval(
                  child: user.profileImageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: user.profileImageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const CircularProgressIndicator(),
                        )
                      : Container(
                          color: Colors.blue.shade300,
                          child: const Icon(Icons.person, size: 50, color: Colors.white),
                        ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name ?? 'User Name',
                      style: AppTextStyles.h2.copyWith(color: Colors.white, fontSize: 24),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFB800),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        user.badge,
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: Colors.white, size: 28),
                onPressed: () => _navigateToEditProfile(user),
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.white, size: 28),
                onPressed: _handleLogout,
              ),
            ],
          ),
          const SizedBox(height: 32),
          _buildSectionToggle(),
        ],
      ),
    );
  }

  Widget _buildSectionToggle() {
    return Row(
      children: [
        GestureDetector(
          onTap: () => setState(() => _selectedSection = 0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            decoration: BoxDecoration(
              color: _selectedSection == 0 
                  ? Colors.white 
                  : Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(32),
            ),
            child: Center(
              child: Text(
                'Your Uploads',
                style: TextStyle(
                  color: _selectedSection == 0 ? Colors.black : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: () {
            setState(() => _selectedSection = 1);
            // Refresh profile data when switching to Favourites to get latest favorites
            context.read<ProfileBloc>().add(FetchProfileRequested());
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            decoration: BoxDecoration(
              color: _selectedSection == 1 
                  ? Colors.white 
                  : Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(32),
            ),
            child: Center(
              child: Text(
                'Favourites',
                style: TextStyle(
                  color: _selectedSection == 1 ? Colors.black : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFavSubTabs() {
    return Container(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedFavTab = 0),
              child: Column(
                children: [
                  Text(
                    'Food',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _selectedFavTab == 0 ? Colors.black : Colors.black26,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 2, 
                    color: _selectedFavTab == 0 ? Colors.black : Colors.transparent,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedFavTab = 1),
              child: Column(
                children: [
                  Text(
                    'Restaurant',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _selectedFavTab == 1 ? Colors.black : Colors.black26,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 2, 
                    color: _selectedFavTab == 1 ? Colors.black : Colors.transparent,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridContent(List<Post> posts, List<Post> favPosts, List<Restaurant> favRestaurants) {
    List<dynamic> itemsToDisplay = [];
    if (_selectedSection == 0) {
      itemsToDisplay = posts;
    } else {
      itemsToDisplay = _selectedFavTab == 0 ? favPosts : favRestaurants;
    }

    if (itemsToDisplay.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Center(child: Text('No items found')),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.708, // Same as Explore Grid
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: itemsToDisplay.length,
      itemBuilder: (context, index) {
        final item = itemsToDisplay[index];
        if (item is Post) {
          return _buildPostCard(item);
        } else {
          // Restaurant card (simple for now)
          return _buildRestaurantCard(item);
        }
      },
    );
  }

  Widget _buildPostCard(Post post) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => PostDetailScreen(post: post)),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          image: DecorationImage(
            image: CachedNetworkImageProvider(post.imageUrl),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withOpacity(0.8),
              ],
              stops: const [0.6, 1.0],
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                post.dishName ?? '',
                style: AppTextStyles.bodyMedium.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                post.restaurant?.name ?? '',
                style: AppTextStyles.caption.copyWith(color: Colors.white70),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRestaurantCard(Restaurant restaurant) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => RestaurantDetailScreen(restaurant: restaurant)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircleAvatar(
              backgroundColor: AppColors.primary,
              radius: 24,
              child: Icon(Icons.restaurant, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              restaurant.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              restaurant.locationName ?? restaurant.address ?? 'No address',
              style: const TextStyle(color: Colors.black38, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToEditProfile(User user) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => EditProfileScreen(user: user)),
    );
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<AuthBloc>().add(LogoutRequested());
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
