const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();

async function check() {
    try {
        const userCount = await prisma.user.count();
        const postCount = await prisma.post.count();
        const restaurantCount = await prisma.restaurant.count();
        console.log(JSON.stringify({ userCount, postCount, restaurantCount }, null, 2));
    } catch (e) {
        console.error('Database connection error:', e.message);
    } finally {
        await prisma.$disconnect();
    }
}

check();
