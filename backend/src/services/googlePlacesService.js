const axios = require('axios');

const GOOGLE_PLACES_API_KEY = process.env.GOOGLE_MAPS_API_KEY;

/**
 * Fetch restaurant details including photos from Google Places API
 * @param {string} placeId - Google Place ID
 * @returns {Promise<Object>} - Restaurant details with photo URLs
 */
const getPlaceDetails = async (placeId) => {
    try {
        const response = await axios.get('https://maps.googleapis.com/maps/api/place/details/json', {
            params: {
                place_id: placeId,
                fields: 'name,photos,icon,rating,user_ratings_total',
                key: GOOGLE_PLACES_API_KEY
            }
        });

        if (response.data.status !== 'OK') {
            console.error(`[Google Places] Error: ${response.data.status}`);
            return null;
        }

        const result = response.data.result;

        // Get photo URLs (max 5 photos)
        const photoUrls = result.photos?.slice(0, 5).map(photo =>
            getPhotoUrl(photo.photo_reference, 400) // 400px width
        ) || [];

        return {
            name: result.name,
            icon: result.icon,
            rating: result.rating,
            totalRatings: result.user_ratings_total,
            photos: photoUrls,
            logoUrl: photoUrls[0] || result.icon // Use first photo as logo, fallback to icon
        };
    } catch (error) {
        console.error('[Google Places] API Error:', error.message);
        return null;
    }
};

/**
 * Generate Google Places Photo URL
 * @param {string} photoReference - Photo reference from Places API
 * @param {number} maxWidth - Maximum width of the photo
 * @returns {string} - Photo URL
 */
const getPhotoUrl = (photoReference, maxWidth = 400) => {
    return `https://maps.googleapis.com/maps/api/place/photo?maxwidth=${maxWidth}&photo_reference=${photoReference}&key=${GOOGLE_PLACES_API_KEY}`;
};

/**
 * Search for a place and get its Place ID
 * @param {string} query - Search query (e.g., "Burger King Connaught Place Delhi")
 * @param {number} lat - Latitude
 * @param {number} lng - Longitude
 * @returns {Promise<Object>} - Place details with Place ID
 */
const searchPlace = async (query, lat, lng) => {
    try {
        const response = await axios.get('https://maps.googleapis.com/maps/api/place/textsearch/json', {
            params: {
                query: query,
                location: `${lat},${lng}`,
                radius: 1000,
                key: GOOGLE_PLACES_API_KEY
            }
        });

        if (response.data.status !== 'OK' || !response.data.results.length) {
            console.error(`[Google Places] No results for: ${query}`);
            return null;
        }

        const place = response.data.results[0];

        return {
            placeId: place.place_id,
            name: place.name,
            address: place.formatted_address,
            lat: place.geometry.location.lat,
            lng: place.geometry.location.lng,
            rating: place.rating,
            icon: place.icon
        };
    } catch (error) {
        console.error('[Google Places] Search Error:', error.message);
        return null;
    }
};

module.exports = {
    getPlaceDetails,
    getPhotoUrl,
    searchPlace
};
