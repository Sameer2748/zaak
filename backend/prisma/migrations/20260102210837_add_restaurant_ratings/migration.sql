-- AlterTable
ALTER TABLE "restaurants" ADD COLUMN     "rating" DECIMAL(2,1),
ADD COLUMN     "user_ratings_total" INTEGER;
