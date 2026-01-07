import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../data/models/restaurant_model.dart';
import '../widgets/restaurant_modal.dart';
import 'package:zaak_app/core/services/location_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class RestaurantSearchScreen extends StatefulWidget {
  const RestaurantSearchScreen({super.key});

  @override
  State<RestaurantSearchScreen> createState() => _RestaurantSearchScreenState();
}

class _RestaurantSearchScreenState extends State<RestaurantSearchScreen> {
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  List<Restaurant> _restaurants = [];
  List<Restaurant> _filteredRestaurants = [];
  bool _isLoading = true;
  Restaurant? _selectedRestaurant;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  bool _showSearchResults = false;
  
  // Default location (Patna, India)
  static const LatLng _defaultLocation = LatLng(25.5941, 85.1376);
  LatLng _currentLocation = _defaultLocation;

  @override
  void initState() {
    super.initState();
    print('RestaurantSearchScreen initialized');
    _fetchRestaurants();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    if (query.isEmpty) {
      setState(() {
        _showSearchResults = false;
        _filteredRestaurants = [];
        _markers.clear(); // Hide markers when search is cleared
      });
    } else {
      final filtered = _restaurants
          .where((r) => r.name.toLowerCase().contains(query))
          .toList();
      setState(() {
        _showSearchResults = true;
        _filteredRestaurants = filtered;
      });
      _updateMarkersForFiltered(filtered);
    }
  }



  Future<void> _fetchRestaurants() async {
    try {
      final apiClient = context.read<ApiClient>();
      
      // Get current location
      final position = await LocationService.getCurrentPosition();
      
      if (position != null && mounted) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
        });
        
        // Move camera to user location immediately if map is ready
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(_currentLocation, 14),
        );
      }
      
      // Fetch restaurants with posts near location
      final response = await apiClient.dio.get(
        '/restaurants/nearby',
        queryParameters: {
          if (position != null) 'lat': position.latitude,
          if (position != null) 'lng': position.longitude,
          'radius': 3000, // Global discovery for Map/Search
          'onlyWithPosts': 'false', // Show all restaurants as requested
        },
      );
      
      if (response.data['success'] == true) {
        final List restaurantsJson = response.data['restaurants'];
        final fetchedRestaurants = restaurantsJson
            .map((json) => Restaurant.fromJson(json))
            .where((r) => r.latitude != null && r.longitude != null)
            .toList();
        
        if (mounted) {
          setState(() {
            _restaurants = fetchedRestaurants;
            _isLoading = false;
          });
          // Create markers and move camera to fit markers if restaurants found
          _updateMarkersForFiltered(fetchedRestaurants, shouldMoveCamera: fetchedRestaurants.isNotEmpty);
        }
      }
    } catch (e) {
      print('Error fetching restaurants: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _updateMarkersForFiltered(List<Restaurant> restaurants, {bool shouldMoveCamera = false}) async {
    print('Creating markers for ${restaurants.length} restaurants');
    final markers = <Marker>{};
    
    for (final restaurant in restaurants) {
      if (restaurant.latitude != null && restaurant.longitude != null) {
        try {
          final icon = await _createCustomMarker(restaurant);
          
          markers.add(
            Marker(
              markerId: MarkerId(restaurant.id),
              position: LatLng(restaurant.latitude!, restaurant.longitude!),
              icon: icon,
              onTap: () {
                if (mounted) {
                  setState(() {
                    _selectedRestaurant = restaurant;
                  });
                }
              },
            ),
          );
        } catch (e) {
          print('Error creating marker for ${restaurant.name}: $e');
        }
      }
    }
    
    if (mounted) {
      setState(() {
        _markers = markers;
      });

      if (shouldMoveCamera && restaurants.isNotEmpty) {
        _fitMapToRestaurants(restaurants);
      }
    }
  }

  void _fitMapToRestaurants(List<Restaurant> restaurants) {
    if (restaurants.isEmpty || _mapController == null) return;

    double? minLat, maxLat, minLng, maxLng;
    for (final res in restaurants) {
      if (res.latitude == null || res.longitude == null) continue;
      if (minLat == null || res.latitude! < minLat) minLat = res.latitude;
      if (maxLat == null || res.latitude! > maxLat) maxLat = res.latitude;
      if (minLng == null || res.longitude! < minLng) minLng = res.longitude;
      if (maxLng == null || res.longitude! > maxLng) maxLng = res.longitude;
    }

    if (minLat != null) {
      // Zoom out a bit if there's only one marker or they are very close
      if (maxLat! - minLat < 0.001 && maxLng! - minLng! < 0.001) {
        _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(LatLng(minLat, minLng!), 14),
        );
      } else {
        _mapController!.animateCamera(
          CameraUpdate.newLatLngBounds(
            LatLngBounds(
              southwest: LatLng(minLat, minLng!),
              northeast: LatLng(maxLat, maxLng!),
            ),
            50, // padding
          ),
        );
      }
    }
  }

  Future<BitmapDescriptor> _createCustomMarker(Restaurant restaurant) async {
    const size = 150.0; // Increased size slightly for better visibility
    final pictureRecorder = ui.PictureRecorder();
    final canvas = Canvas(pictureRecorder);
    
    // Get logo URL (photo from Google)
    final imageUrl = restaurant.logoUrl;
    ui.Image? restaurantImage;

    if (imageUrl != null) {
      try {
        final file = await DefaultCacheManager().getSingleFile(imageUrl);
        final bytes = await file.readAsBytes();
        final codec = await ui.instantiateImageCodec(bytes, targetWidth: 120, targetHeight: 120);
        final frame = await codec.getNextFrame();
        restaurantImage = frame.image;
      } catch (e) {
        print('Error loading marker image for ${restaurant.name}: $e');
      }
    }

    // Draw background circle (border)
    final outerPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.fill;
    
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2,
      outerPaint,
    );

    // Draw white inner circle
    final innerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2 - 4,
      innerPaint,
    );

    if (restaurantImage != null) {
      // Draw the restaurant image in a circle
      final imageSize = size - 16;
      final imageRect = Rect.fromCenter(
        center: const Offset(size / 2, size / 2),
        width: imageSize,
        height: imageSize,
      );
      
      canvas.save();
      canvas.clipPath(Path()..addOval(imageRect));
      
      final src = Rect.fromLTWH(0, 0, restaurantImage.width.toDouble(), restaurantImage.height.toDouble());
      canvas.drawImageRect(restaurantImage, src, imageRect, Paint());
      
      canvas.restore();
    } else {
      // Fallback: Draw first letter
      final firstLetter = restaurant.name.isNotEmpty ? restaurant.name[0].toUpperCase() : 'R';
      final textPainter = TextPainter(
        text: TextSpan(
          text: firstLetter,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 60,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          (size - textPainter.width) / 2,
          (size - textPainter.height) / 2,
        ),
      );
    }
    
    // Draw a small "pointer" at the bottom
    final pointerPath = Path()
      ..moveTo(size / 2 - 15, size - 10)
      ..lineTo(size / 2 + 15, size - 10)
      ..lineTo(size / 2, size)
      ..close();
    
    canvas.drawPath(pointerPath, outerPaint);

    final picture = pictureRecorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  Color _getColorForRestaurant(String name) {
    // Generate consistent color based on restaurant name
    final colors = [
      const Color(0xFFE53935), // Red
      const Color(0xFFFF6F00), // Orange
      const Color(0xFF1E3A8A), // Dark Blue
      const Color(0xFF7C3AED), // Purple
      const Color(0xFF059669), // Green
      const Color(0xFFDC2626), // Bright Red
      const Color(0xFFEA580C), // Dark Orange
    ];
    
    final hash = name.hashCode.abs();
    return colors[hash % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Google Map
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _currentLocation,
                    zoom: 14,
                  ),
                  markers: _markers,
                  onMapCreated: (controller) {
                    _mapController = controller;
                  },
                  onTap: (_) {
                    // Dismiss search results and keyboard when tapping map
                    _searchFocus.unfocus();
                    setState(() {
                      _showSearchResults = false;
                    });
                  },
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                ),
          
          // Glassmorphic Search Bar
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _searchController,
                        focusNode: _searchFocus,
                        decoration: InputDecoration(
                          hintText: 'Search for Restaurants',
                          hintStyle: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                          prefixIcon: Icon(Icons.search, color: Colors.grey[700], size: 24),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: Icon(Icons.clear, color: Colors.grey[700]),
                                  onPressed: () {
                                    _searchController.clear();
                                    _searchFocus.unfocus();
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                        ),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ),
                
                // Search Results Dropdown
                if (_showSearchResults && _filteredRestaurants.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    constraints: const BoxConstraints(maxHeight: 300),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: _filteredRestaurants.length,
                      separatorBuilder: (context, index) => Divider(
                        height: 1,
                        color: Colors.grey[200],
                      ),
                      itemBuilder: (context, index) {
                        final restaurant = _filteredRestaurants[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _getColorForRestaurant(restaurant.name),
                            child: Text(
                              restaurant.name[0].toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            restaurant.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Text(
                            restaurant.address ?? restaurant.locationName ?? '',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () async {
                            final selectedRes = restaurant;
                            _searchController.clear();
                            _searchFocus.unfocus();
                            
                            // Create marker for the selected restaurant explicitly
                            final icon = await _createCustomMarker(selectedRes);
                            final marker = Marker(
                              markerId: MarkerId(selectedRes.id),
                              position: LatLng(selectedRes.latitude!, selectedRes.longitude!),
                              icon: icon,
                              onTap: () {
                                if (mounted) {
                                  setState(() {
                                    _selectedRestaurant = selectedRes;
                                  });
                                }
                              },
                            );

                            setState(() {
                              _showSearchResults = false;
                              _selectedRestaurant = selectedRes;
                              _markers.clear();
                              _markers.add(marker); // Keep only this marker
                            });
                            
                            // Move camera to restaurant location
                            if (selectedRes.latitude != null && selectedRes.longitude != null) {
                              _mapController?.animateCamera(
                                CameraUpdate.newLatLngZoom(
                                  LatLng(selectedRes.latitude!, selectedRes.longitude!),
                                  16,
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          
          // Zoom Controls
          Positioned(
            bottom: 120,
            right: 16,
            child: Column(
              children: [
                // Zoom In
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.add, color: Colors.black87),
                    onPressed: () async {
                      final currentZoom = await _mapController?.getZoomLevel() ?? 14;
                      _mapController?.animateCamera(
                        CameraUpdate.zoomTo(currentZoom + 1),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                // Zoom Out
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.remove, color: Colors.black87),
                    onPressed: () async {
                      final currentZoom = await _mapController?.getZoomLevel() ?? 14;
                      _mapController?.animateCamera(
                        CameraUpdate.zoomTo(currentZoom - 1),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          
          // Restaurant Modal
          if (_selectedRestaurant != null)
            RestaurantModal(
              restaurant: _selectedRestaurant!,
              onDismiss: () {
                setState(() {
                  _selectedRestaurant = null;
                });
              },
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }
}
