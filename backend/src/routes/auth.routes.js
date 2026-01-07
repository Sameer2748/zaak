const express = require('express');
const router = express.Router();
const authController = require('../controllers/authController');

const { protect } = require('../middleware/auth');

// Email OTP (Primary)
router.post('/send-email-otp', authController.sendEmailOtp);
router.post('/verify-email-otp', authController.verifyEmailOtp);

// Phone OTP (Legacy)
router.post('/send-otp', authController.sendOtp);
router.post('/verify-otp', authController.verifyOtp);
router.get('/me', protect, authController.getMe);
router.put('/profile', protect, authController.updateProfile);
router.post('/preferences', protect, authController.updatePreferences);
router.post('/sync-contacts', protect, authController.syncContacts);
router.post('/posts/:id/favorite', protect, authController.toggleFavoritePost);
router.post('/restaurants/:id/favorite', protect, authController.toggleFavoriteRestaurant);
router.post('/logout', protect, authController.logout);

module.exports = router;
