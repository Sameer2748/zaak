const express = require('express');
const router = express.Router();
const postController = require('../controllers/postController');
const { protect } = require('../middleware/auth');

router.get('/', postController.getPosts);
router.get('/upload-url', protect, postController.getUploadUrl);
router.post('/', protect, postController.createPost);
router.get('/friends', protect, postController.getFriendPosts);
router.get('/:id', postController.getPostById);
router.post('/:postId/comments', protect, postController.addComment);
router.get('/:postId/comments', postController.getPostComments);
router.post('/:postId/favorite', protect, postController.toggleFavoritePost);

module.exports = router;
