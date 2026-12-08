-- Users can choose their own username; changes are limited to one every 14 days.
ALTER TABLE "User" ADD COLUMN "usernameChangedAt" TIMESTAMP(3);
