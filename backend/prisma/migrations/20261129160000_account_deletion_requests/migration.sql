-- Public account-deletion requests (niikat.com/delete-account, Google Play requirement).
CREATE TYPE "DeletionRequestStatus" AS ENUM ('PENDING', 'VERIFYING', 'COMPLETED', 'REJECTED');

CREATE TABLE "AccountDeletionRequest" (
    "id" TEXT NOT NULL,
    "contact" TEXT NOT NULL,
    "userIdText" TEXT,
    "reason" TEXT,
    "matchedUserId" TEXT,
    "status" "DeletionRequestStatus" NOT NULL DEFAULT 'PENDING',
    "adminNote" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "AccountDeletionRequest_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "AccountDeletionRequest_status_createdAt_idx" ON "AccountDeletionRequest"("status", "createdAt");
