import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { ReportReason, ReportStatus } from '@prisma/client';
import { R2StorageService } from '../media/r2-storage.service';
import { PrismaService } from '../prisma/prisma.service';

const TARGETS = [
  'userId',
  'postId',
  'reelId',
  'storyId',
  'commentId',
  'reelCommentId',
] as const;

@Injectable()
export class ReportsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly storage: R2StorageService,
  ) {}

  async create(
    reporterId: string,
    dto: {
      userId?: string;
      postId?: string;
      reelId?: string;
      storyId?: string;
      commentId?: string;
      reelCommentId?: string;
      reason: ReportReason;
      details?: string;
    },
  ) {
    const set = TARGETS.filter((t) => dto[t]);
    if (set.length !== 1) {
      throw new BadRequestException(
        'Report exactly one thing: a user, post, reel, story or comment',
      );
    }
    // A clear 404 for a mistyped/deleted target rather than a database error.
    const exists = await this.targetExists(dto);
    if (!exists) throw new NotFoundException('That content no longer exists');

    return this.prisma.report.create({
      data: {
        reporterId,
        reportedUserId: dto.userId,
        reportedPostId: dto.postId,
        reportedReelId: dto.reelId,
        reportedStoryId: dto.storyId,
        reportedCommentId: dto.commentId,
        reportedReelCommentId: dto.reelCommentId,
        reason: dto.reason,
        details: dto.details,
      },
    });
  }

  private async targetExists(
    dto: Record<string, string | undefined>,
  ): Promise<boolean> {
    const select = { select: { id: true } } as const;
    if (dto.userId)
      return !!(await this.prisma.user.findUnique({
        where: { id: dto.userId },
        ...select,
      }));
    if (dto.postId)
      return !!(await this.prisma.areaPost.findUnique({
        where: { id: dto.postId },
        ...select,
      }));
    if (dto.reelId)
      return !!(await this.prisma.reel.findUnique({
        where: { id: dto.reelId },
        ...select,
      }));
    if (dto.storyId)
      return !!(await this.prisma.story.findUnique({
        where: { id: dto.storyId },
        ...select,
      }));
    if (dto.commentId) {
      return !!(await this.prisma.areaPostComment.findUnique({
        where: { id: dto.commentId },
        ...select,
      }));
    }
    if (dto.reelCommentId) {
      return !!(await this.prisma.reelComment.findUnique({
        where: { id: dto.reelCommentId },
        ...select,
      }));
    }
    return false;
  }

  async list(status: ReportStatus | undefined, page: number, pageSize: number) {
    const who = {
      select: { id: true, name: true, username: true, avatarUrl: true },
    } as const;
    const [items, total] = await Promise.all([
      this.prisma.report.findMany({
        where: status ? { status } : undefined,
        include: {
          reporter: who,
          reportedUser: who,
          reportedPost: {
            select: {
              id: true,
              title: true,
              description: true,
              imageUrls: true,
              videoUrl: true,
              user: who,
            },
          },
          reportedReel: {
            select: { id: true, caption: true, videoUrl: true, user: who },
          },
          reportedStory: {
            select: { id: true, mediaUrl: true, mediaType: true, user: who },
          },
          reportedComment: { select: { id: true, body: true, author: who } },
          reportedReelComment: {
            select: { id: true, body: true, author: who },
          },
        },
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * pageSize,
        take: pageSize,
      }),
      this.prisma.report.count({ where: status ? { status } : undefined }),
    ]);
    return { items, total, page, pageSize };
  }

  setStatus(id: string, status: ReportStatus) {
    return this.prisma.report.update({ where: { id }, data: { status } });
  }

  /**
   * Moderator takedown: deletes the reported post/reel/story/comment (and
   * its stored files), then closes this report and every other open report
   * about the same content. Reported *accounts* are handled with suspend or
   * delete on the user instead.
   */
  async removeReportedContent(reportId: string) {
    const r = await this.prisma.report.findUnique({ where: { id: reportId } });
    if (!r) throw new NotFoundException('Report not found');

    if (r.reportedPostId) {
      const post = await this.prisma.areaPost.findUnique({
        where: { id: r.reportedPostId },
      });
      if (post) {
        // Post reports cascade with the post, so close them first.
        await this.closeAll({ reportedPostId: post.id });
        await this.prisma.areaPost.delete({ where: { id: post.id } });
        await this.storage.deleteByUrls([
          ...post.imageUrls,
          post.videoUrl,
          post.audioUrl,
        ]);
      }
      return { removed: 'post' };
    }
    if (r.reportedReelId) {
      const reel = await this.prisma.reel.findUnique({
        where: { id: r.reportedReelId },
      });
      await this.closeAll({ reportedReelId: r.reportedReelId });
      if (reel) {
        await this.prisma.reel.delete({ where: { id: reel.id } });
        await this.storage.deleteByUrls([reel.videoUrl]);
      }
      return { removed: 'reel' };
    }
    if (r.reportedStoryId) {
      const story = await this.prisma.story.findUnique({
        where: { id: r.reportedStoryId },
      });
      await this.closeAll({ reportedStoryId: r.reportedStoryId });
      if (story) {
        await this.prisma.story.delete({ where: { id: story.id } });
        await this.storage.deleteByUrls([story.mediaUrl, story.audioUrl]);
      }
      return { removed: 'story' };
    }
    if (r.reportedCommentId) {
      await this.closeAll({ reportedCommentId: r.reportedCommentId });
      await this.prisma.areaPostComment.deleteMany({
        where: { id: r.reportedCommentId },
      });
      return { removed: 'comment' };
    }
    if (r.reportedReelCommentId) {
      await this.closeAll({ reportedReelCommentId: r.reportedReelCommentId });
      await this.prisma.reelComment.deleteMany({
        where: { id: r.reportedReelCommentId },
      });
      return { removed: 'comment' };
    }
    throw new BadRequestException(
      'This report is about an account - suspend or delete the user instead',
    );
  }

  private closeAll(where: Record<string, string>) {
    return this.prisma.report.updateMany({
      where: { ...where, status: ReportStatus.OPEN },
      data: { status: ReportStatus.REVIEWED },
    });
  }
}
