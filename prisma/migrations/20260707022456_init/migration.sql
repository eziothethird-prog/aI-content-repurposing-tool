-- CreateEnum
CREATE TYPE "Tone" AS ENUM ('profesional', 'santai', 'storytelling');

-- CreateEnum
CREATE TYPE "Provider" AS ENUM ('nvidia', 'anthropic');

-- CreateTable
CREATE TABLE "Generation" (
    "id" TEXT NOT NULL,
    "originalContent" TEXT NOT NULL,
    "platforms" TEXT[],
    "tone" "Tone" NOT NULL,
    "results" JSONB NOT NULL,
    "provider" "Provider" NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Generation_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "Generation_createdAt_idx" ON "Generation"("createdAt");
