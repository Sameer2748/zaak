import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:zaak_app/features/explore/data/models/post_model.dart';
import 'package:zaak_app/features/explore/data/models/comment_model.dart';
import 'package:zaak_app/features/explore/presentation/bloc/post_detail_bloc.dart';
import 'package:zaak_app/features/explore/presentation/bloc/post_detail_state.dart';
import 'package:zaak_app/features/explore/presentation/bloc/explore_bloc.dart';
import 'package:zaak_app/features/explore/presentation/screens/restaurant_detail_screen.dart';
import 'package:zaak_app/core/constants/app_colors.dart';
import 'package:zaak_app/core/constants/app_dimensions.dart';
import 'package:zaak_app/core/constants/app_text_styles.dart';

class PostDetailScreen extends StatefulWidget {
  final Post post;

  const PostDetailScreen({super.key, required this.post});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<PostDetailBloc>().add(FetchPostDetailRequested(widget.post.id));
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _submitComment() {
    if (_commentController.text.trim().isEmpty) return;
    context.read<PostDetailBloc>().add(
      AddCommentRequested(widget.post.id, _commentController.text.trim()),
    );
    _commentController.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PostDetailBloc, PostDetailState>(
      listener: (context, state) {
        if (state is PostDetailSuccess && state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message!),
              backgroundColor: state.messageType == 'success' ? Colors.green : Colors.red,
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      child: BlocBuilder<PostDetailBloc, PostDetailState>(
        builder: (context, state) {
          if (state is PostDetailLoading) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }

          if (state is PostDetailFailure) {
            return Scaffold(
              body: Center(child: Text('Error: ${state.message}')),
            );
          }

          if (state is! PostDetailSuccess) {
            return const Scaffold(body: Center(child: Text('No data')));
          }

          final displayPost = state.post;
          final comments = state.comments;
          final isAddingComment = state.isAddingComment;

          return Scaffold(
            backgroundColor: Colors.white,
            body: Stack(
            children: [
              SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildImageHeader(displayPost),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildPostInfo(displayPost),
                          const SizedBox(height: 24),
                          _buildUserInfo(displayPost),
                          const SizedBox(height: 24),
                          _buildTags(displayPost),
                          const SizedBox(height: 32),
                          _buildCommentsSection(comments, isAddingComment),
                          const SizedBox(height: 32),
                          _buildRelatedPosts(), // Placeholder
                          const SizedBox(height: 120),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildTopBar(displayPost),
            ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar(Post displayPost) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      left: 10,
      right: 10,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          CircleAvatar(
            backgroundColor: Colors.white,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          CircleAvatar(
            backgroundColor: Colors.white,
            child: IconButton(
              icon: Icon(
                displayPost.isFavorite ? Icons.favorite : Icons.favorite_border,
                color: displayPost.isFavorite ? Colors.red : Colors.black,
              ),
              onPressed: () {
                context.read<PostDetailBloc>().add(TogglePostFavoriteRequested(displayPost.id));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageHeader(Post post) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
          child: CachedNetworkImage(
            imageUrl: post.imageUrl,
            width: double.infinity,
            height: 480,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          bottom: 24,
          left: 20,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 16),
                const SizedBox(width: 4),
                Text(
                  '${post.rating ?? 0.0} | 120 Ratings',
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPostInfo(Post post) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          post.dishName ?? 'Unknown Dish',
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () {
            if (post.restaurant != null) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => RestaurantDetailScreen(restaurant: post.restaurant!),
                ),
              );
            }
          },
          child: Row(
            children: [
              const Icon(Icons.location_on, color: AppColors.primary, size: 18),
              const SizedBox(width: 4),
              Text(
                post.restaurant?.name ?? 'Unknown Restaurant',
                style: const TextStyle(color: Colors.black54, fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUserInfo(Post post) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Uploaded By', style: TextStyle(color: Colors.black38, fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundImage: post.user?.profileImageUrl != null
                  ? CachedNetworkImageProvider(post.user!.profileImageUrl!)
                  : null,
              child: post.user?.profileImageUrl == null ? const Icon(Icons.person) : null,
            ),
            const SizedBox(width: 12),
            Text(
              post.user?.name ?? 'Anonymous',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTags(Post post) {
    if (post.tags == null || post.tags!.isEmpty) return const SizedBox();
    return Wrap(
      spacing: 8,
      children: post.tags!.map((tag) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(tag, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13)),
      )).toList(),
    );
  }

  Widget _buildCommentsSection(List<Comment> comments, bool isAddingComment) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Comments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
        const SizedBox(height: 16),
        _buildCommentInput(isAddingComment),
        const SizedBox(height: 24),
        ...comments.map((comment) => _buildCommentItem(comment)),
      ],
    );
  }

  Widget _buildCommentInput(bool isAddingComment) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: TextField(
        controller: _commentController,
        maxLines: 3,
        decoration: InputDecoration(
          hintText: 'Add a Comment',
          hintStyle: const TextStyle(color: Colors.black26, fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
          suffixIcon: IconButton(
            icon: isAddingComment 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.send, color: AppColors.primary),
            onPressed: isAddingComment ? null : _submitComment,
          ),
        ),
      ),
    );
  }

  Widget _buildCommentItem(Comment comment) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundImage: comment.user?.profileImageUrl != null
                ? CachedNetworkImageProvider(comment.user!.profileImageUrl!)
                : null,
            child: comment.user?.profileImageUrl == null ? const Icon(Icons.person, size: 18) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  comment.user?.name ?? 'Anonymous',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  comment.content,
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRelatedPosts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Related Posts',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black, fontFamily: 'Inter'),
        ),
        const SizedBox(height: 16),
        BlocBuilder<ExploreBloc, ExploreState>(
          builder: (context, state) {
            List<Post> related = [];
            if (state is ExploreSuccess) {
              related = state.posts.where((p) => p.id != widget.post.id).take(4).toList();
            }

            if (related.isEmpty) {
              return Row(
                children: [
                  Expanded(child: _buildRelatedPostPlaceholder()),
                  const SizedBox(width: 12),
                  Expanded(child: _buildRelatedPostPlaceholder()),
                ],
              );
            }

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: related.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.708,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemBuilder: (context, index) {
                final post = related[index];
                return GestureDetector(
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => PostDetailScreen(post: post)),
                    );
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: CachedNetworkImage(
                      imageUrl: post.imageUrl,
                      fit: BoxFit.cover,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildRelatedPostPlaceholder() {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: AppColors.lightGrey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Center(child: Icon(Icons.image, color: Colors.black12, size: 40)),
    );
  }
}
