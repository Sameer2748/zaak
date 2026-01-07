import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../explore/data/models/restaurant_model.dart';
import '../../../explore/data/repositories/restaurant_repository_impl.dart';
import '../../../explore/presentation/screens/restaurant_detail_screen.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/location_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Restaurant> _results = [];
  bool _isLoading = false;
  List<Restaurant> _nearbySuggestions = [];
  List<String> _recentSearches = [];
  static const String _recentSearchesKey = 'recent_searches';

  @override
  void initState() {
    super.initState();
    _loadInitialSuggestions();
    _loadRecentSearches();
  }

  Future<void> _loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _recentSearches = prefs.getStringList(_recentSearchesKey) ?? [];
    });
  }

  Future<void> _saveRecentSearch(String query) async {
    if (query.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final List<String> current = prefs.getStringList(_recentSearchesKey) ?? [];
    
    // Remove if already exists to move to top
    current.remove(query);
    current.insert(0, query);
    
    // Keep only last 5
    final List<String> updated = current.take(5).toList();
    await prefs.setStringList(_recentSearchesKey, updated);
    setState(() {
      _recentSearches = updated;
    });
  }

  Future<void> _loadInitialSuggestions() async {
    setState(() => _isLoading = true);
    try {
      final position = await LocationService.getCurrentPosition();
      if (position != null) {
        final repo = context.read<RestaurantRepository>();
        final results = await repo.getNearbyRestaurants(
          position.latitude, 
          position.longitude, 
          onlyWithPosts: false,
          radius: 500
        );
        setState(() {
          _nearbySuggestions = results;
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _search(String query) async {
    if (query.isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _isLoading = true);
    try {
      final position = await LocationService.getCurrentPosition();
      if (position != null) {
        final repo = context.read<RestaurantRepository>();
        final results = await repo.getNearbyRestaurants(
          position.latitude, 
          position.longitude, 
          onlyWithPosts: false,
          radius: 500
        );
        setState(() {
          _results = results.where((r) => r.name.toLowerCase().contains(query.toLowerCase())).toList();
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search Bar matching Map style
              _buildSearchBar(),
              const SizedBox(height: 24),
              
              if (_isLoading)
                const Expanded(child: Center(child: CircularProgressIndicator()))
              else
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_searchController.text.isEmpty) ...[
                          if (_recentSearches.isNotEmpty) ...[
                            Text('Recent Searches', 
                              style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold, fontSize: 18)
                            ),
                            const SizedBox(height: 12),
                            ..._recentSearches.map((query) => _buildTextTile(query, Icons.history)),
                            const SizedBox(height: 32),
                          ],
                          Text('Trending Searches', 
                            style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold, fontSize: 18)
                          ),
                          const SizedBox(height: 12),
                          _buildTextTile('Kimchi Salad', Icons.trending_up, color: Colors.purple),
                          _buildTextTile('Veg Paneer Burger', Icons.trending_up, color: Colors.purple),
                          _buildTextTile('Chicken Dumpling', Icons.trending_up, color: Colors.purple),
                          _buildTextTile('Quinoa Bowl', Icons.trending_up, color: Colors.purple),
                          _buildTextTile('Spicy Tuna Roll', Icons.trending_up, color: Colors.purple),
                          const SizedBox(height: 32),
                          Text('Nearby Restaurants', 
                            style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold, fontSize: 18)
                          ),
                          const SizedBox(height: 12),
                          ..._nearbySuggestions.map((r) => _buildRestaurantTile(r)),
                        ] else ...[
                          Text('Search Results', 
                            style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold, fontSize: 18)
                          ),
                          const SizedBox(height: 16),
                          if (_results.isEmpty)
                            const Center(child: Text('No restaurants found near you'))
                          else
                            ..._results.map((r) => _buildRestaurantTile(r)),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(27),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Icon(Icons.search, color: Colors.grey[600], size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: _search,
              onSubmitted: (value) {
                if (value.isNotEmpty) {
                  _saveRecentSearch(value);
                }
              },
              decoration: InputDecoration(
                hintText: 'Search for Restaurants',
                border: InputBorder.none,
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 16),
                suffixIcon: _searchController.text.isNotEmpty 
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        _search('');
                      },
                    )
                  : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextTile(String title, IconData icon, {Color? color}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color ?? Colors.grey[400], size: 20),
      title: Text(title, style: AppTextStyles.bodyLarge),
      onTap: () {
        _searchController.text = title;
        _search(title);
        _saveRecentSearch(title);
      },
    );
  }

  Widget _buildRestaurantTile(Restaurant restaurant) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: restaurant.logoUrl != null 
          ? ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(restaurant.logoUrl!, fit: BoxFit.cover),
            )
          : const Icon(Icons.restaurant, color: AppColors.primary),
      ),
      title: Text(restaurant.name, style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
      subtitle: Text(restaurant.address ?? restaurant.locationName ?? '', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.lightGrey)),
      trailing: const Icon(Icons.chevron_right, color: AppColors.lightGrey),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RestaurantDetailScreen(restaurant: restaurant),
          ),
        );
      },
    );
  }
}
