const express = require('express');
const router = express.Router();
const restaurantController = require('../controllers/restaurantController');
const { protect } = require('../middleware/auth');

router.get('/nearby', restaurantController.getNearbyRestaurants);
router.get('/:id/posts', restaurantController.getRestaurantPosts);
router.get('/:id', restaurantController.getRestaurantDetails);
router.post('/', protect, restaurantController.createRestaurant);
router.post('/:restaurantId/favorite', protect, restaurantController.toggleFavoriteRestaurant);

module.exports = router;
