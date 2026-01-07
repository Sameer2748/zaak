const prisma = require('../config/prisma');
const storageService = require('../services/storageService');

exports.getUploadUrl = async (req, res, next) => {
    try {
        const { fileName, contentType } = req.query;
        if (!fileName || !contentType) {
            return res.status(400).json({ message: 'fileName and contentType are required' });
        }

        const data = await storageService.getUploadPresignedUrl(fileName, contentType);
        res.status(200).json({ success: true, ...data });
    } catch (error) {
        next(error);
    }
};

exports.createPost = async (req, res, next) => {
    try {
        const { dishName, imageUrl, rating, review, tags, category, restaurantId, restaurantData } = req.body;
        const userId = req.user.id;

        let finalRestaurantId = restaurantId;

        // If restaurantData is provided (from Google Places), ensure it exists in our DB
        if (restaurantData && restaurantData.googlePlaceId) {
            const restaurant = await prisma.restaurant.upsert({
                where: { googlePlaceId: restaurantData.googlePlaceId },
                update: {
                    name: restaurantData.name,
                    address: restaurantData.address,
                    latitude: restaurantData.latitude,
                    longitude: restaurantData.longitude,
                    locationName: restaurantData.locationName
                },
                create: {
                    googlePlaceId: restaurantData.googlePlaceId,
                    name: restaurantData.name,
                    address: restaurantData.address,
                    latitude: restaurantData.latitude,
                    longitude: restaurantData.longitude,
                    locationName: restaurantData.locationName
                }
            });
            finalRestaurantId = restaurant.id;
        }

        if (!finalRestaurantId) {
            return res.status(400).json({ message: 'Restaurant information is required' });
        }

        const post = await prisma.post.create({
            data: {
                dishName,
                imageUrl,
                rating: rating ? parseInt(rating) : null,
                review,
                tags: tags || [],
                category,
                restaurantId: finalRestaurantId,
                userId
            },
            include: {
                user: {
                    select: { id: true, name: true, profileImageUrl: true }
                },
                restaurant: true
            }
        });

        res.status(201).json({ success: true, post });
    } catch (error) {
        next(error);
    }
};

exports.addComment = async (req, res, next) => {
    try {
        const { postId } = req.params;
        const { content } = req.body;
        const userId = req.user.id;

        if (!content) {
            return res.status(400).json({ message: 'Comment content is required' });
        }

        const comment = await prisma.comment.create({
            data: {
                content,
                postId,
                userId
            },
            include: {
                user: {
                    select: { id: true, name: true, profileImageUrl: true }
                }
            }
        });

        res.status(201).json({ success: true, comment });
    } catch (error) {
        next(error);
    }
};

exports.getPostComments = async (req, res, next) => {
    try {
        const { postId } = req.params;

        const comments = await prisma.comment.findMany({
            where: { postId },
            include: {
                user: {
                    select: { id: true, name: true, profileImageUrl: true }
                }
            },
            orderBy: { createdAt: 'desc' }
        });

        res.status(200).json({ success: true, comments });
    } catch (error) {
        next(error);
    }
};

exports.getPosts = async (req, res, next) => {
    try {
        const { lat, lng, radius = 50 } = req.query; // radius in km

        const posts = await prisma.post.findMany({
            include: {
                user: {
                    select: { id: true, name: true, profileImageUrl: true, phoneNumber: true }
                },
                restaurant: true,
                favoritedBy: {
                    select: { userId: true }
                }
            },
            orderBy: {
                createdAt: 'desc'
            }
        });

        let filteredPosts = posts;
        if (lat && lng) {
            const latitude = parseFloat(lat);
            const longitude = parseFloat(lng);

            filteredPosts = posts.filter(post => {
                if (!post.restaurant || !post.restaurant.latitude || !post.restaurant.longitude) return false;

                const distance = calculateDistance(
                    latitude,
                    longitude,
                    parseFloat(post.restaurant.latitude),
                    parseFloat(post.restaurant.longitude)
                );
                return distance <= parseFloat(radius);
            }).map(post => {
                const distance = calculateDistance(
                    latitude,
                    longitude,
                    parseFloat(post.restaurant.latitude),
                    parseFloat(post.restaurant.longitude)
                );
                return { ...post, distance };
            }).sort((a, b) => a.distance - b.distance);
        }

        res.status(200).json({ success: true, posts: filteredPosts.slice(0, 50) });
    } catch (error) {
        next(error);
    }
};

exports.getPostById = async (req, res, next) => {
    try {
        const post = await prisma.post.findUnique({
            where: { id: req.params.id },
            include: {
                user: {
                    select: { id: true, name: true, profileImageUrl: true }
                },
                restaurant: true,
                favoritedBy: {
                    select: { userId: true }
                }
            }
        });

        if (!post) {
            return res.status(404).json({ message: 'Post not found' });
        }

        res.status(200).json({ success: true, post });
    } catch (error) {
        next(error);
    }
};

exports.toggleFavoritePost = async (req, res, next) => {
    try {
        const { postId } = req.params;
        const userId = req.user.id;

        const existingFavorite = await prisma.favoritePost.findUnique({
            where: {
                userId_postId: {
                    userId,
                    postId
                }
            }
        });

        if (existingFavorite) {
            await prisma.favoritePost.delete({
                where: { id: existingFavorite.id }
            });
            return res.status(200).json({ success: true, message: 'Post un-favorited', isFavorited: false });
        } else {
            await prisma.favoritePost.create({
                data: {
                    userId,
                    postId
                }
            });
            return res.status(201).json({ success: true, message: 'Post favorited', isFavorited: true });
        }
    } catch (error) {
        next(error);
    }
};

exports.getFriendPosts = async (req, res, next) => {
    try {
        const { lat, lng, radius = 50 } = req.query; // radius in km
        const userId = req.user.id;

        // Get current user's profile and contacts
        const user = await prisma.user.findUnique({
            where: { id: userId },
            select: { email: true, contacts: true, phoneNumber: true }
        });

        console.log(`\n[DEBUG - FriendPosts] Fetching for user: ${user?.email} (${userId})`);
        console.log(`[DEBUG - FriendPosts] User's own phone: ${user?.phoneNumber}`);
        console.log(`[DEBUG - FriendPosts] Total synced contacts: ${user?.contacts?.length || 0}`);

        if (!user || !user.contacts || user.contacts.length === 0) {
            console.log(`[DEBUG - FriendPosts] No contacts found for user.`);
            return res.status(200).json({ success: true, posts: [] });
        }

        // Simple normalization for search - match last 10 digits
        const cleanContacts = user.contacts.map(c => c.replace(/\D/g, ''));
        console.log(`[DEBUG - FriendPosts] Sample cleaned contacts (top 3): ${cleanContacts.slice(0, 3).join(', ')}`);

        // Find users matching these contacts
        const friendUsers = await prisma.user.findMany({
            where: {
                OR: [
                    { phoneNumber: { in: user.contacts } },
                    ...cleanContacts.map(c => {
                        const last10 = c.slice(-10);
                        if (last10.length < 10) return { id: 'invalid' }; // Avoid partial matches
                        return {
                            phoneNumber: { endsWith: last10 }
                        };
                    })
                ]
            },
            select: { id: true, email: true, phoneNumber: true, name: true }
        });

        const activeFriendUsers = friendUsers.filter(u => u.id !== userId);
        console.log(`[DEBUG - FriendPosts] Matched ${activeFriendUsers.length} active friend users in DB:`);
        activeFriendUsers.forEach(f => {
            console.log(`  - Friend: ${f.name || 'No Name'} | Phone: ${f.phoneNumber} | Email: ${f.email}`);
        });

        if (activeFriendUsers.length === 0) {
            return res.status(200).json({ success: true, posts: [] });
        }

        const friendIds = activeFriendUsers.map(u => u.id);

        // Fetch posts from these friends
        const posts = await prisma.post.findMany({
            where: {
                userId: { in: friendIds }
            },
            include: {
                user: {
                    select: { id: true, name: true, profileImageUrl: true, phoneNumber: true }
                },
                restaurant: true,
                favoritedBy: {
                    select: { userId: true }
                }
            },
            orderBy: {
                createdAt: 'desc'
            }
        });

        console.log(`[DEBUG - FriendPosts] Found total ${posts.length} posts from friends.`);

        // If location is provided, filter and sort by distance
        // INCREASING default radius for friends to 10000km (global) as social posts are usually global
        const searchRadius = parseFloat(req.query.radius) || 10000;

        let filteredPosts = posts;
        if (lat && lng) {
            const latitude = parseFloat(lat);
            const longitude = parseFloat(lng);

            filteredPosts = posts.filter(post => {
                if (!post.restaurant || !post.restaurant.latitude || !post.restaurant.longitude) return false;

                const distance = calculateDistance(
                    latitude,
                    longitude,
                    parseFloat(post.restaurant.latitude),
                    parseFloat(post.restaurant.longitude)
                );
                return distance <= searchRadius;
            }).map(post => {
                const distance = calculateDistance(
                    latitude,
                    longitude,
                    parseFloat(post.restaurant.latitude),
                    parseFloat(post.restaurant.longitude)
                );
                return { ...post, distance };
            }).sort((a, b) => a.distance - b.distance);
        }

        console.log(`[DEBUG - FriendPosts] Returning ${filteredPosts.length} posts after distance filtering (${searchRadius}km).`);
        res.status(200).json({ success: true, posts: filteredPosts });
    } catch (error) {
        console.error('[DEBUG - FriendPosts] Error:', error);
        next(error);
    }
};

function calculateDistance(lat1, lon1, lat2, lon2) {
    const R = 6371; // km
    const dLat = (lat2 - lat1) * Math.PI / 180;
    const dLon = (lon2 - lon1) * Math.PI / 180;
    const a =
        Math.sin(dLat / 2) * Math.sin(dLat / 2) +
        Math.cos(lat1 * Math.PI / 180) * Math.cos(lat2 * Math.PI / 180) *
        Math.sin(dLon / 2) * Math.sin(dLon / 2);
    const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    return R * c;
}

