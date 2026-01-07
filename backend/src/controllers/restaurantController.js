const prisma = require('../config/prisma');
const googlePlacesService = require('../services/googlePlacesService');

exports.getNearbyRestaurants = async (req, res, next) => {
    try {
        const { lat, lng, radius = 100, onlyWithPosts = 'true', search } = req.query; // radius in km
        console.log(`[getNearbyRestaurants] query: lat=${lat}, lng=${lng}, radius=${radius}, onlyWithPosts=${onlyWithPosts}, search=${search}`);

        const restaurants = await prisma.restaurant.findMany({
            include: {
                _count: {
                    select: { posts: true }
                }
            }
        });

        console.log(`[getNearbyRestaurants] total restaurants in DB: ${restaurants.length}`);

        let filteredRestaurants = restaurants;

        // Filter by search term if provided
        if (search && search.trim()) {
            const searchLower = search.toLowerCase().trim();
            filteredRestaurants = filteredRestaurants.filter(r =>
                r.name.toLowerCase().includes(searchLower) ||
                (r.address && r.address.toLowerCase().includes(searchLower)) ||
                (r.locationName && r.locationName.toLowerCase().includes(searchLower))
            );
            console.log(`[getNearbyRestaurants] after search filter: ${filteredRestaurants.length} restaurants`);
        }

        // Filter by post existence if requested
        if (onlyWithPosts === 'true') {
            filteredRestaurants = filteredRestaurants.filter(r => r._count.posts > 0);
        }

        if (lat && lng) {
            const latitude = parseFloat(lat);
            const longitude = parseFloat(lng);

            filteredRestaurants = filteredRestaurants.filter(restaurant => {
                if (!restaurant.latitude || !restaurant.longitude) return false;

                const distance = calculateDistance(
                    latitude,
                    longitude,
                    parseFloat(restaurant.latitude),
                    parseFloat(restaurant.longitude)
                );
                return distance <= parseFloat(radius);
            }).map(restaurant => {
                const distance = calculateDistance(
                    latitude,
                    longitude,
                    parseFloat(restaurant.latitude),
                    parseFloat(restaurant.longitude)
                );
                return { ...restaurant, distance };
            }).sort((a, b) => a.distance - b.distance);
        }

        console.log(`[getNearbyRestaurants] returning ${filteredRestaurants.length} restaurants`);

        // Background enrichment for restaurants missing photoUrl
        const needsEnrichment = filteredRestaurants
            .filter(r => r.googlePlaceId && (!r.photoUrl || !r.googleIcon))
            .slice(0, 3); // Limit to 3 per request to avoid overhead

        if (needsEnrichment.length > 0) {
            console.log(`[AUTH] Background enriching ${needsEnrichment.length} restaurants...`);
            needsEnrichment.forEach(async (r) => {
                try {
                    const details = await googlePlacesService.getPlaceDetails(r.googlePlaceId);
                    if (details) {
                        await prisma.restaurant.update({
                            where: { id: r.id },
                            data: {
                                photoUrl: details.logoUrl,
                                googleIcon: details.icon,
                                rating: details.rating,
                                userRatingsTotal: details.totalRatings
                            }
                        });
                    }
                } catch (err) {
                    console.error(`[AUTH] Failed to enrich ${r.name}:`, err.message);
                }
            });
        }

        res.status(200).json({ success: true, restaurants: filteredRestaurants });
    } catch (error) {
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

exports.getRestaurantDetails = async (req, res, next) => {
    try {
        const restaurant = await prisma.restaurant.findUnique({
            where: { id: req.params.id },
            include: {
                posts: {
                    include: {
                        user: {
                            select: { id: true, name: true, profileImageUrl: true }
                        }
                    }
                }
            }
        });

        if (!restaurant) {
            return res.status(404).json({ message: 'Restaurant not found' });
        }

        // Fetch Google details if missing and we have a place ID
        if (restaurant.googlePlaceId && (!restaurant.photoUrl || !restaurant.googleIcon)) {
            try {
                const details = await googlePlacesService.getPlaceDetails(restaurant.googlePlaceId);
                if (details) {
                    const updatedRestaurant = await prisma.restaurant.update({
                        where: { id: restaurant.id },
                        data: {
                            photoUrl: details.logoUrl,
                            googleIcon: details.icon,
                            rating: details.rating,
                            userRatingsTotal: details.totalRatings
                        },
                        include: {
                            posts: {
                                include: {
                                    user: {
                                        select: { id: true, name: true, profileImageUrl: true }
                                    }
                                }
                            }
                        }
                    });
                    return res.status(200).json({ success: true, restaurant: updatedRestaurant });
                }
            } catch (e) {
                console.error('[RestaurantController] Failed to enrich restaurant with Google details:', e.message);
            }
        }

        res.status(200).json({ success: true, restaurant });
    } catch (error) {
        next(error);
    }
};

exports.getRestaurantPosts = async (req, res, next) => {
    try {
        const { id } = req.params;

        const posts = await prisma.post.findMany({
            where: { restaurantId: id },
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

        res.status(200).json({ success: true, posts });
    } catch (error) {
        next(error);
    }
};

exports.createRestaurant = async (req, res, next) => {
    try {
        const restaurant = await prisma.restaurant.create({
            data: req.body
        });
        res.status(201).json({ success: true, restaurant });
    } catch (error) {
        next(error);
    }
};

exports.toggleFavoriteRestaurant = async (req, res, next) => {
    try {
        const { restaurantId } = req.params;
        const userId = req.user.id;

        const existingFavorite = await prisma.favoriteRestaurant.findUnique({
            where: {
                userId_restaurantId: {
                    userId,
                    restaurantId
                }
            }
        });

        if (existingFavorite) {
            await prisma.favoriteRestaurant.delete({
                where: { id: existingFavorite.id }
            });
            return res.status(200).json({ success: true, message: 'Restaurant un-favorited', isFavorited: false });
        } else {
            await prisma.favoriteRestaurant.create({
                data: {
                    userId,
                    restaurantId
                }
            });
            return res.status(201).json({ success: true, message: 'Restaurant favorited', isFavorited: true });
        }
    } catch (error) {
        next(error);
    }
};
