import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:zaak_app/features/map/presentation/bloc/map_bloc.dart';
import 'package:zaak_app/features/map/presentation/bloc/map_event.dart';
import 'package:zaak_app/features/map/presentation/bloc/map_state.dart';
import 'package:zaak_app/core/constants/app_colors.dart';
import 'dart:ui' as ui;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:zaak_app/features/explore/data/models/restaurant_model.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  final TextEditingController _searchController = TextEditingController();
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    // Request location permission and load restaurants
    context.read<MapBloc>().add(const RequestLocationPermission());
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  Future<Set<Marker>> _getMarkers(List<Restaurant> restaurants) async {
    final markers = <Marker>{};
    for (final restaurant in restaurants) {
      final icon = await _createCustomMarker(restaurant);
      markers.add(
        Marker(
          markerId: MarkerId(restaurant.id),
          position: LatLng(
            restaurant.latitude ?? 0.0,
            restaurant.longitude ?? 0.0,
          ),
          infoWindow: InfoWindow(
            title: restaurant.name,
            snippet: restaurant.address,
          ),
          icon: icon,
        ),
      );
    }
    return markers;
  }

  Future<void> _rebuildMarkers(List<Restaurant> restaurants) async {
    final markers = await _getMarkers(restaurants);
    if (mounted) {
      setState(() {
        _markers = markers;
      });
    }
  }

  Future<BitmapDescriptor> _createCustomMarker(Restaurant restaurant) async {
    const size = 150.0;
    final pictureRecorder = ui.PictureRecorder();
    final canvas = Canvas(pictureRecorder);
    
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

    final outerPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.fill;
    
    canvas.drawCircle(const Offset(size / 2, size / 2), size / 2, outerPaint);

    final innerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    
    canvas.drawCircle(const Offset(size / 2, size / 2), size / 2 - 4, innerPaint);

    if (restaurantImage != null) {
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
        Offset((size - textPainter.width) / 2, (size - textPainter.height) / 2),
      );
    }
    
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocListener<MapBloc, MapState>(
        listener: (context, state) {
          if (state is MapSuccess) {
            // Move camera to user location on success if map is already created
            _mapController?.animateCamera(
              CameraUpdate.newLatLngZoom(
                LatLng(state.latitude, state.longitude),
                state.zoom,
              ),
            );
            // Re-generate markers with images
            _rebuildMarkers(state.filteredRestaurants);
          }
        },
        child: BlocBuilder<MapBloc, MapState>(
          builder: (context, state) {
            if (state is MapLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is LocationPermissionDenied) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.location_off, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    const Text('Location permission is required'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        context.read<MapBloc>().add(const RequestLocationPermission());
                      },
                      child: const Text('Grant Permission'),
                    ),
                  ],
                ),
              );
            }

            if (state is MapFailure) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text(state.message),
                  ],
                ),
              );
            }

            if (state is MapSuccess) {
              final markers = _getMarkers(state.filteredRestaurants);

              return Stack(
                children: [
                  // Google Map
                  GoogleMap(
                    onMapCreated: _onMapCreated,
                    initialCameraPosition: CameraPosition(
                      target: LatLng(state.latitude, state.longitude),
                      zoom: state.zoom,
                    ),
                    markers: _markers,
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    mapToolbarEnabled: false,
                  ),

                // Search bar at the top
                Positioned(
                  top: MediaQuery.of(context).padding.top + 16,
                  left: 16,
                  right: 16,
                  child: _buildSearchBar(),
                ),

                // Current location button
                Positioned(
                  bottom: 100,
                  right: 16,
                  child: _buildCurrentLocationButton(),
                ),
              ],
            );
          }

          // Initial state - show loading
          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: Colors.grey[600], size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search restaurants...',
                hintStyle: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 14,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                suffixIcon: _searchController.text.isNotEmpty 
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        context.read<MapBloc>().add(const SearchRestaurants(''));
                      },
                    )
                  : null,
              ),
              onChanged: (query) {
                context.read<MapBloc>().add(SearchRestaurants(query));
                setState(() {}); // To update clear icon visibility
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentLocationButton() {
    return Container(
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
        icon: const Icon(Icons.my_location, color: AppColors.primary),
        onPressed: () {
          context.read<MapBloc>().add(const GetCurrentLocation());
        },
      ),
    );
  }
}
