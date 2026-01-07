/*
  Warnings:

  - Made the column `email` on table `users` required. This step will fail if there are existing NULL values in that column.

*/
-- DropIndex
DROP INDEX "users_phone_number_key";

-- AlterTable
ALTER TABLE "posts" ADD COLUMN     "category" TEXT;

-- AlterTable
ALTER TABLE "users" ALTER COLUMN "phone_number" DROP NOT NULL,
ALTER COLUMN "email" SET NOT NULL;
