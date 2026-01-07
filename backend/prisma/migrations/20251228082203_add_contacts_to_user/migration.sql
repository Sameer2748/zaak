-- AlterTable
ALTER TABLE "users" ADD COLUMN     "contacts" TEXT[] DEFAULT ARRAY[]::TEXT[];
