const jwt = require('jsonwebtoken');
const prisma = require('../config/prisma');
const smsService = require('../services/smsService');
const axios = require('axios');

// Mock OTP storage (for both phone and email)
const otpStore = new Map();

// Brevo email service
const sendBrevoEmail = async (to, subject, htmlContent) => {
    try {
        const response = await axios.post(
            'https://api.brevo.com/v3/smtp/email',
            {
                sender: {
                    name: 'Zaak',
                    email: process.env.SES_FROM_EMAIL || 'noreply@zaak.com'
                },
                to: [{ email: to }],
                subject: subject,
                htmlContent: htmlContent
            },
            {
                headers: {
                    'api-key': process.env.BREVO_API_KEY,
                    'Content-Type': 'application/json'
                }
            }
        );
        return response.data;
    } catch (error) {
        console.error('[Brevo] Email sending failed:', error.response?.data || error.message);
        throw error;
    }
};

// Email OTP - NEW PRIMARY METHOD
exports.sendEmailOtp = async (req, res, next) => {
    try {
        let { email } = req.body;
        if (!email) {
            return res.status(400).json({ message: 'Email is required' });
        }

        // Normalize email
        email = email.trim().toLowerCase();

        // Generate 6-digit OTP
        const otp = Math.floor(100000 + Math.random() * 900000).toString();

        // Store OTP with timestamp (valid for 5 mins)
        otpStore.set(email, {
            otp,
            expires: Date.now() + 5 * 60 * 1000
        });

        console.log(`[AUTH] Email OTP for ${email}: ${otp}`);

        // Send email via Brevo
        try {
            await sendBrevoEmail(
                email,
                'Your Zaak Login OTP',
                `
                    <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
                        <div style="text-align: center; margin-bottom: 30px;">
                            <h1 style="color: #FF5722; margin: 0; font-size: 32px; font-weight: bold;">ZAAK</h1>
                        </div>
                        <h2 style="color: #333; font-size: 24px; margin-bottom: 20px;">Welcome to Zaak!</h2>
                        <p style="color: #666; font-size: 16px; line-height: 1.5;">Your OTP code is:</p>
                        <div style="background: linear-gradient(135deg, #FF5722 0%, #FF7043 100%); padding: 25px; text-align: center; border-radius: 12px; margin: 30px 0;">
                            <div style="font-size: 42px; font-weight: bold; letter-spacing: 8px; color: white; font-family: 'Courier New', monospace;">
                                ${otp}
                            </div>
                        </div>
                        <p style="color: #666; font-size: 14px; line-height: 1.5;">This code will expire in <strong>5 minutes</strong>.</p>
                        <p style="color: #999; font-size: 12px; margin-top: 30px; padding-top: 20px; border-top: 1px solid #eee;">
                            If you didn't request this code, please ignore this email.
                        </p>
                    </div>
                `
            );
            console.log(`[AUTH] Email sent successfully to ${email} via Brevo`);
        } catch (emailError) {
            console.error(`[AUTH] Brevo email sending failed:`, emailError.message);
            // Continue anyway - OTP is logged to console for development
        }

        res.status(200).json({
            success: true,
            message: 'OTP sent successfully to your email'
        });
    } catch (error) {
        next(error);
    }
};

exports.verifyEmailOtp = async (req, res, next) => {
    try {
        let { email, otp } = req.body;

        if (!email || !otp) {
            return res.status(400).json({ message: 'Email and OTP are required' });
        }

        // Normalize email
        email = email.trim().toLowerCase();

        // HARDCODED TEST ACCOUNT FOR APP STORE / PLAY STORE VERIFICATION
        const testAccounts = {
            'zaak-test@gmail.com': 'zaak-test',
            'test-zaak@gmail.com': '000000'
        };

        const isTestAccount = testAccounts.hasOwnProperty(email);

        if (isTestAccount) {
            console.log(`[AUTH] Test account login attempt for ${email}`);

            // For test account, OTP field is used as password
            if (otp !== testAccounts[email]) {
                console.log(`[AUTH] Test account password verification failed`);
                return res.status(401).json({ message: 'Invalid credentials' });
            }

            console.log(`[AUTH] Test account authenticated successfully`);

            // Find or create test user
            let user = await prisma.user.findUnique({
                where: { email }
            });

            if (!user) {
                user = await prisma.user.create({
                    data: {
                        email,
                        name: 'Zaak Test User',
                        phoneNumber: null
                    }
                });
                console.log(`[AUTH] Created new test user account`);
            }

            // Generate JWT for test user
            const token = jwt.sign(
                { id: user.id, email: user.email },
                process.env.JWT_SECRET || 'zaak_secret_key_123_change_me',
                { expiresIn: process.env.JWT_EXPIRY || '7d' }
            );

            return res.status(200).json({
                success: true,
                token,
                user,
                isNewUser: false
            });
        }

        // NORMAL OTP FLOW FOR ALL OTHER USERS
        const storedData = otpStore.get(email);

        console.log(`[AUTH] Verifying OTP for ${email}`);
        console.log(`[AUTH] Received OTP: ${otp} (type: ${typeof otp})`);
        console.log(`[AUTH] Stored data:`, storedData);
        console.log(`[AUTH] OTP match: ${storedData?.otp === otp}`);
        console.log(`[AUTH] Expired: ${Date.now() > storedData?.expires}`);

        if (!storedData || storedData.otp !== otp || Date.now() > storedData.expires) {
            console.log(`[AUTH] OTP verification failed for ${email}`);
            return res.status(401).json({ message: 'Invalid or expired OTP' });
        }

        // Clean up OTP
        otpStore.delete(email);

        // Find or Create user by email
        let user = await prisma.user.findUnique({
            where: { email }
        });

        let isNewUser = false;
        if (!user) {
            user = await prisma.user.create({
                data: {
                    email,
                    phoneNumber: null // Phone is optional now
                }
            });
            isNewUser = true;
        }

        // Generate JWT
        if (!process.env.JWT_SECRET) {
            console.warn('[AUTH] JWT_SECRET is missing in .env! Using temporary fallback for development.');
        }

        const token = jwt.sign(
            { id: user.id, email: user.email },
            process.env.JWT_SECRET || 'zaak_secret_key_123_change_me',
            { expiresIn: process.env.JWT_EXPIRY || '7d' }
        );

        res.status(200).json({
            success: true,
            token,
            user,
            isNewUser
        });
    } catch (error) {
        next(error);
    }
};

// Phone OTP - LEGACY (keeping for backward compatibility)
exports.sendOtp = async (req, res, next) => {
    try {
        let { phoneNumber } = req.body;
        if (!phoneNumber) {
            return res.status(400).json({ message: 'Phone number is required' });
        }

        // Normalize phone number: trim and strip all whitespace
        phoneNumber = phoneNumber.trim().replace(/\s+/g, '');
        if (!phoneNumber.startsWith('+')) {
            phoneNumber = phoneNumber.length === 10 ? `+91${phoneNumber}` : `+${phoneNumber}`;
        }

        // Generate 5-digit OTP
        const otp = Math.floor(10000 + Math.random() * 90000).toString();

        // Store OTP with timestamp (valid for 5 mins)
        otpStore.set(phoneNumber, {
            otp,
            expires: Date.now() + 5 * 60 * 1000
        });

        console.log(`[AUTH] OTP for ${phoneNumber}: ${otp}`);

        // Send real SMS (if credentials exist)
        await smsService.sendSmsOtp(phoneNumber, otp);

        res.status(200).json({
            success: true,
            message: 'OTP sent successfully'
        });
    } catch (error) {
        next(error);
    }
};

exports.verifyOtp = async (req, res, next) => {
    try {
        let { phoneNumber, otp } = req.body;

        if (!phoneNumber || !otp) {
            return res.status(400).json({ message: 'Phone number and OTP are required' });
        }

        // Normalize phone number: trim and strip all whitespace
        phoneNumber = phoneNumber.trim().replace(/\s+/g, '');
        if (!phoneNumber.startsWith('+')) {
            phoneNumber = phoneNumber.length === 10 ? `+91${phoneNumber}` : `+${phoneNumber}`;
        }

        const storedData = otpStore.get(phoneNumber);

        if (!storedData || storedData.otp !== otp || Date.now() > storedData.expires) {
            return res.status(401).json({ message: 'Invalid or expired OTP' });
        }

        // Clean up OTP
        otpStore.delete(phoneNumber);

        // Find or Create user
        let user = await prisma.user.findUnique({
            where: { phoneNumber }
        });

        let isNewUser = false;
        if (!user) {
            user = await prisma.user.create({
                data: { phoneNumber }
            });
            isNewUser = true;
        }

        // Generate JWT
        if (!process.env.JWT_SECRET) {
            console.warn('[AUTH] JWT_SECRET is missing in .env! Using temporary fallback for development.');
        }

        const token = jwt.sign(
            { id: user.id, phoneNumber: user.phoneNumber },
            process.env.JWT_SECRET || 'zaak_secret_key_123_change_me',
            { expiresIn: process.env.JWT_EXPIRY || '7d' }
        );

        res.status(200).json({
            success: true,
            token,
            user,
            isNewUser
        });
    } catch (error) {
        next(error);
    }
};

exports.getMe = async (req, res, next) => {
    try {
        const user = await prisma.user.findUnique({
            where: { id: req.user.id },
            include: {
                posts: {
                    include: { restaurant: true },
                    orderBy: { createdAt: 'desc' }
                },
                favoritePosts: {
                    include: {
                        post: {
                            include: {
                                restaurant: true,
                                user: {
                                    select: { id: true, name: true, profileImageUrl: true }
                                }
                            }
                        }
                    }
                },
                favoriteRestaurants: {
                    include: {
                        restaurant: true
                    }
                }
            }
        });

        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }

        res.status(200).json({
            success: true,
            user
        });
    } catch (error) {
        next(error);
    }
};

exports.updatePreferences = async (req, res, next) => {
    try {
        const { foodPreferences, restaurantTypes } = req.body;

        let preferences = await prisma.userPreference.findFirst({
            where: { userId: req.user.id }
        });

        if (preferences) {
            preferences = await prisma.userPreference.update({
                where: { id: preferences.id },
                data: {
                    foodPreferences,
                    restaurantTypes
                }
            });
        } else {
            preferences = await prisma.userPreference.create({
                data: {
                    userId: req.user.id,
                    foodPreferences,
                    restaurantTypes
                }
            });
        }

        res.status(200).json({
            success: true,
            preferences
        });
    } catch (error) {
        next(error);
    }
};

exports.updateProfile = async (req, res, next) => {
    try {
        const { name, phoneNumber, profileImageUrl } = req.body;
        const userId = req.user.id;

        // Email cannot be changed (it's the primary identifier)
        const user = await prisma.user.update({
            where: { id: userId },
            data: {
                name,
                phoneNumber, // Can be added/updated
                profileImageUrl
            }
        });

        res.status(200).json({
            success: true,
            user
        });
    } catch (error) {
        if (error.code === 'P2002') {
            return res.status(400).json({ message: 'Phone number already in use' });
        }
        next(error);
    }
};

exports.toggleFavoritePost = async (req, res, next) => {
    try {
        const userId = req.user.id;
        const postId = req.params.id;

        const existing = await prisma.favoritePost.findUnique({
            where: {
                userId_postId: { userId, postId }
            }
        });

        if (existing) {
            await prisma.favoritePost.delete({
                where: { id: existing.id }
            });
            return res.status(200).json({ success: true, message: 'Removed from favorites', favorited: false });
        } else {
            await prisma.favoritePost.create({
                data: { userId, postId }
            });
            return res.status(200).json({ success: true, message: 'Added to favorites', favorited: true });
        }
    } catch (error) {
        next(error);
    }
};

exports.toggleFavoriteRestaurant = async (req, res, next) => {
    try {
        const userId = req.user.id;
        const restaurantId = req.params.id;

        const existing = await prisma.favoriteRestaurant.findUnique({
            where: {
                userId_restaurantId: { userId, restaurantId }
            }
        });

        if (existing) {
            await prisma.favoriteRestaurant.delete({
                where: { id: existing.id }
            });
            return res.status(200).json({ success: true, message: 'Removed from favorites', favorited: false });
        } else {
            await prisma.favoriteRestaurant.create({
                data: { userId, restaurantId }
            });
            return res.status(200).json({ success: true, message: 'Added to favorites', favorited: true });
        }
    } catch (error) {
        next(error);
    }
};

exports.logout = (req, res) => {
    res.status(200).json({ success: true, message: 'Logged out successfully' });
};

exports.syncContacts = async (req, res, next) => {
    try {
        const { contacts } = req.body;
        if (!contacts || !Array.isArray(contacts)) {
            return res.status(400).json({ message: 'Contacts array is required' });
        }

        // Simple normalization: strip non-digits for comparison if needed
        // But for now, we'll store them as-is from the app
        await prisma.user.update({
            where: { id: req.user.id },
            data: { contacts }
        });

        res.status(200).json({
            success: true,
            message: 'Contacts synced successfully'
        });
    } catch (error) {
        next(error);
    }
};
