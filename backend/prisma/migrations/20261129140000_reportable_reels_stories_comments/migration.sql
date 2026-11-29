-- More report reasons (Play UGC + Child Safety Standards policies).
ALTER TYPE "ReportReason" ADD VALUE 'CHILD_SAFETY';
ALTER TYPE "ReportReason" ADD VALUE 'HATE_SPEECH';
ALTER TYPE "ReportReason" ADD VALUE 'VIOLENCE';
ALTER TYPE "ReportReason" ADD VALUE 'SCAM';
ALTER TYPE "ReportReason" ADD VALUE 'IMPERSONATION';

-- Reels, stories and comments can be reported.
ALTER TABLE "Report" ADD COLUMN "reportedReelId" TEXT;
ALTER TABLE "Report" ADD COLUMN "reportedStoryId" TEXT;
ALTER TABLE "Report" ADD COLUMN "reportedCommentId" TEXT;
ALTER TABLE "Report" ADD COLUMN "reportedReelCommentId" TEXT;

ALTER TABLE "Report" ADD CONSTRAINT "Report_reportedReelId_fkey" FOREIGN KEY ("reportedReelId") REFERENCES "Reel"("id") ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE "Report" ADD CONSTRAINT "Report_reportedStoryId_fkey" FOREIGN KEY ("reportedStoryId") REFERENCES "Story"("id") ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE "Report" ADD CONSTRAINT "Report_reportedCommentId_fkey" FOREIGN KEY ("reportedCommentId") REFERENCES "AreaPostComment"("id") ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE "Report" ADD CONSTRAINT "Report_reportedReelCommentId_fkey" FOREIGN KEY ("reportedReelCommentId") REFERENCES "ReelComment"("id") ON DELETE SET NULL ON UPDATE CASCADE;
