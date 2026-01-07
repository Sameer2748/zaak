import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

import 'package:zaak_app/features/explore/presentation/bloc/explore_bloc.dart';
import 'package:zaak_app/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:zaak_app/features/profile/presentation/bloc/profile_state.dart';
import 'package:zaak_app/features/explore/data/repositories/post_repository_impl.dart';
import 'package:zaak_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:zaak_app/core/constants/app_colors.dart';
import 'package:zaak_app/core/constants/app_dimensions.dart';
import 'package:zaak_app/core/constants/app_text_styles.dart';
import '../../../../core/services/google_places_service.dart';
import '../../../../shared/widgets/custom_button.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _dishController = TextEditingController();
  final TextEditingController _restaurantController = TextEditingController();
  final TextEditingController _reviewController = TextEditingController();
  
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();
  final GooglePlacesService _placesService = GooglePlacesService();
  
  List<Map<String, dynamic>> _suggestions = [];
  Map<String, dynamic>? _selectedRestaurant;
  
  int _rating = 0;
  String _selectedCategory = 'Veg';
  bool _isLoading = false;
  bool _isSearching = false;

  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;

  @override
  void dispose() {
    _removeOverlay();
    _dishController.dispose();
    _restaurantController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _imageFile = File(image.path);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e')),
      );
    }
  }

  Future<void> _searchPlaces(String query) async {
    if (query.length < 3) {
      setState(() => _suggestions = []);
      _removeOverlay();
      return;
    }

    setState(() => _isSearching = true);
    final results = await _placesService.searchPlaces(query);
    setState(() {
      _suggestions = results;
      _isSearching = false;
    });
    
    if (_suggestions.isNotEmpty) {
      _showOverlay();
    } else {
      _removeOverlay();
    }
  }

  void _showOverlay() {
    _removeOverlay();
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: size.width - (AppDimensions.space24 * 2),
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 85),
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              constraints: const BoxConstraints(maxHeight: 200),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListView.separated(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: _suggestions.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final suggestion = _suggestions[index];
                  return ListTile(
                    title: Text(suggestion['description']),
                    onTap: () async {
                      _restaurantController.text = suggestion['description'];
                      _removeOverlay();
                      final details = await _placesService.getPlaceDetails(suggestion['place_id']);
                      setState(() {
                        _selectedRestaurant = details;
                      });
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  Future<String?> _uploadToS3(File file) async {
    try {
      final authRepo = context.read<AuthRepository>();
      final fileName = p.basename(file.path);
      final extension = p.extension(file.path).replaceAll('.', '');
      final contentType = 'image/$extension';

      print('Requesting presigned URL for: $fileName, $contentType');
      final presignedData = await authRepo.getUploadPresignedUrl(fileName, contentType);
      print('Presigned Data received: $presignedData');
      
      final uploadUrl = presignedData['uploadUrl'];
      final cdnUrl = presignedData['cdnUrl'];

      print('Uploading to S3: $uploadUrl');
      final dio = Dio();
      final bytes = await file.readAsBytes();
      final response = await dio.put(
        uploadUrl,
        data: bytes,
        options: Options(
          headers: {
            'Content-Type': contentType,
            'Content-Length': bytes.length,
          },
        ),
      );
      print('S3 Upload Response Status: ${response.statusCode}');

      return cdnUrl;
    } catch (e) {
      print('S3 Upload Error: $e');
      return null;
    }
  }

  Future<void> _submitPost() async {
    if (_imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select an image')));
      return;
    }
    if (_dishController.text.isEmpty || _rating == 0 || _selectedRestaurant == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in dish name, rating and select a restaurant'))
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final imageUrl = await _uploadToS3(_imageFile!);
      if (imageUrl == null) throw Exception('Image upload failed');

      final postRepo = context.read<PostRepository>();
      await postRepo.createPost({
        'dishName': _dishController.text,
        'imageUrl': imageUrl,
        'rating': _rating,
        'review': _reviewController.text,
        'category': _selectedCategory,
        'tags': ['#NewPost'],
        'restaurantData': _selectedRestaurant,
      });
      
      if (mounted) {
        context.read<ExploreBloc>().add(FetchPostsRequested());
        context.read<ProfileBloc>().add(FetchProfileRequested());
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'))
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Create New Post', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.space24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 240,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F7F7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE0E0E0)),
                  image: _imageFile != null 
                      ? DecorationImage(image: FileImage(_imageFile!), fit: BoxFit.cover) 
                      : null,
                ),
                child: _imageFile == null ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined, size: 48, color: Colors.grey[400]),
                    const SizedBox(height: 12),
                    Text('Add a photo of your dish', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
                  ],
                ) : null,
              ),
            ),
            const SizedBox(height: 24),
            Text('Dish Name', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildTextField(_dishController, 'What did you eat?', Icons.restaurant_menu),
            const SizedBox(height: 20),
            Text('Restaurant', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            CompositedTransformTarget(
              link: _layerLink,
              child: TextField(
                controller: _restaurantController,
                onChanged: _searchPlaces,
                decoration: InputDecoration(
                  hintText: 'Where did you eat?',
                  prefixIcon: const Icon(Icons.location_on_outlined),
                  suffixIcon: _isSearching ? const SizedBox(width: 20, height: 20, child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2))) : null,
                  fillColor: const Color(0xFFF7F7F7),
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('How was it?', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
                Row(
                  children: List.generate(5, (index) => GestureDetector(
                    onTap: () => setState(() => _rating = index + 1),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(
                        index < _rating ? Icons.star : Icons.star_border, 
                        size: 32, 
                        color: index < _rating ? const Color(0xFFFFB800) : Colors.grey[300]
                      ),
                    ),
                  )),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Review (Optional)', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: _reviewController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Share more details about the taste, service, etc.',
                fillColor: const Color(0xFFF7F7F7),
                filled: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 24),
            Text('Category', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildCategoryButton('Veg'),
                const SizedBox(width: 12),
                _buildCategoryButton('Non Veg'),
                const SizedBox(width: 12),
                _buildCategoryButton('Other'),
              ],
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitPost,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  elevation: 0,
                ),
                child: _isLoading 
                    ? const CircularProgressIndicator(color: Colors.white) 
                    : const Text('Post Creation', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, IconData icon) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon),
        fillColor: const Color(0xFFF7F7F7),
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _buildCategoryButton(String label) {
    final isSelected = _selectedCategory == label;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedCategory = label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : const Color(0xFFF7F7F7),
            borderRadius: BorderRadius.circular(28),
            border: isSelected ? null : Border.all(color: const Color(0xFFE0E0E0)),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey[700],
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
