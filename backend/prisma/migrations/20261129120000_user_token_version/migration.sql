-- "Log out of all devices": tokens issued before the current version are rejected.
ALTER TABLE "User" ADD COLUMN "tokenVersion" INTEGER NOT NULL DEFAULT 0;
