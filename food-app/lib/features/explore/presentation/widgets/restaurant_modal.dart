import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/restaurant_model.dart';
import '../screens/restaurant_detail_screen.dart';

class RestaurantModal extends StatefulWidget {
  final Restaurant restaurant;
  final VoidCallback onDismiss;

  const RestaurantModal({
    super.key,
    required this.restaurant,
    required this.onDismiss,
  });

  @override
  State<RestaurantModal> createState() => _RestaurantModalState();
}

class _RestaurantModalState extends State<RestaurantModal> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );

    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDismiss() async {
    await _controller.reverse();
    widget.onDismiss();
  }

  Future<void> _openGoogleMaps() async {
    String query = widget.restaurant.name;
    if (widget.restaurant.address != null && widget.restaurant.address!.isNotEmpty) {
      query += ', ${widget.restaurant.address}';
    } else if (widget.restaurant.locationName != null && widget.restaurant.locationName!.isNotEmpty) {
      query += ', ${widget.restaurant.locationName}';
    }
    
    final encodedQuery = Uri.encodeComponent(query);
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$encodedQuery');
    
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  void _openRestaurantDetail(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => RestaurantDetailScreen(restaurant: widget.restaurant),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleDismiss,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          color: Colors.black.withOpacity(0.3),
          child: Center(
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: GestureDetector(
                onTap: () => _openRestaurantDetail(context),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Restaurant Image
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          height: 167,
                          width: double.infinity,
                          color: Colors.grey[200],
                          child: widget.restaurant.imageUrl != null
                              ? Image.network(
                                  widget.restaurant.imageUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.restaurant, size: 50),
                                )
                              : const Icon(Icons.restaurant, size: 50),
                        ),
                      ),
                      const SizedBox(height: 18),
                      
                      // Restaurant Info
                      Row(
                        children: [
                          // Logo
                          Container(
                            width: 25,
                            height: 25,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFFDCDCDC), width: 0.2),
                            ),
                            child: widget.restaurant.logoUrl != null
                                ? ClipOval(
                                    child: Image.network(
                                      widget.restaurant.logoUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) =>
                                          const Icon(Icons.restaurant, size: 12),
                                    )
                                  )
                                : const Icon(Icons.restaurant, size: 12),
                          ),
                          const SizedBox(width: 8),
                          
                          // Name
                          Expanded(
                            child: Text(
                              widget.restaurant.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF171717),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      
                      // Rating
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${widget.restaurant.rating ?? 4.5} | ${widget.restaurant.userRatingsTotal ?? 120} Ratings',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF171717),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 17),
                      
                      // Get Directions Button
                      GestureDetector(
                        onTap: () {
                          _openGoogleMaps();
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Center(
                            child: Text(
                              'Get Directions',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
