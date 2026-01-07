const prisma = require('./src/config/prisma');

const seed = async () => {
    try {
        console.log('Starting seeding...');

        // Clear existing data
        await prisma.post.deleteMany();
        await prisma.restaurant.deleteMany();
        await prisma.user.deleteMany();

        // 1. DELHI DATA
        const delhiRestaurant = await prisma.restaurant.create({
            data: {
                name: 'Burger King (Delhi)',
                locationName: 'Connaught Place',
                address: 'N-1, Connaught Place, New Delhi',
                latitude: 28.6328,
                longitude: 77.2197,
                googlePlaceId: 'bk_cp_123'
            }
        });

        const user = await prisma.user.create({
            data: {
                email: 'sameer@example.com',
                phoneNumber: '+919999999999',
                name: 'Sameer Rao'
            }
        });

        // Remote Post (Delhi)
        await prisma.post.create({
            data: {
                dishName: 'Delhi Special Burger',
                imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd',
                rating: 5,
                review: 'Classic BK taste in Delhi!',
                tags: ['#Veg', '#Burger'],
                category: 'Veg',
                restaurantId: delhiRestaurant.id,
                userId: user.id
            }
        });

        console.log('Seeding completed successfully with Delhi data');
        await prisma.$disconnect();
        process.exit(0);
    } catch (error) {
        console.error('Seeding failed:', error);
        await prisma.$disconnect();
        process.exit(1);
    }
};

seed();
