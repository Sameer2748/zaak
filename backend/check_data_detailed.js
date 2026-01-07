const prisma = require('./src/config/prisma');

async function check() {
    const restaurants = await prisma.restaurant.findMany();
    console.log('RESTAURANTS:');
    console.log(JSON.stringify(restaurants, null, 2));

    const posts = await prisma.post.findMany({
        include: { restaurant: true }
    });
    console.log('\nPOSTS:');
    console.log(JSON.stringify(posts.map(p => ({
        dishName: p.dishName,
        restaurant: p.restaurant.name,
        lat: p.restaurant.latitude,
        lng: p.restaurant.longitude
    })), null, 2));

    await prisma.$disconnect();
}

check();
