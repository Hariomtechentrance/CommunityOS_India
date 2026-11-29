/* eslint-disable @typescript-eslint/no-unsafe-member-access -- inspecting jest mocks */
// Google Play's user-generated-content rules: people can delete what they
// post, report anything objectionable, and moderators can take it down.
import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { AreaService } from './area/area.service';
import { ReportsService } from './reports/reports.service';

jest.mock('firebase-admin/auth', () => ({ getAuth: jest.fn() }));

const unused = {} as never;

function area(
  prisma: object,
  storage = { deleteByUrls: jest.fn() },
  blocked = false,
) {
  const blocks = { isBlockedEitherWay: jest.fn().mockResolvedValue(blocked) };
  return {
    svc: new AreaService(
      prisma as never,
      unused,
      unused,
      unused,
      unused,
      blocks as never,
      unused,
      unused,
      storage as never,
    ),
    storage,
  };
}

describe('deleting your own content', () => {
  const post = {
    id: 'p1',
    userId: 'owner',
    imageUrls: ['https://m/x.jpg'],
    videoUrl: null,
    audioUrl: null,
  };

  it('the author can delete their post, and its files go too', async () => {
    const prisma = {
      areaPost: {
        findUnique: jest.fn().mockResolvedValue(post),
        delete: jest.fn(),
      },
    };
    const { svc, storage } = area(prisma);
    await svc.deletePost('p1', 'owner');
    expect(prisma.areaPost.delete).toHaveBeenCalledWith({
      where: { id: 'p1' },
    });
    expect(storage.deleteByUrls).toHaveBeenCalledWith([
      'https://m/x.jpg',
      null,
      null,
    ]);
  });

  it('nobody else can delete it by changing the id', async () => {
    const prisma = {
      areaPost: {
        findUnique: jest.fn().mockResolvedValue(post),
        delete: jest.fn(),
      },
    };
    const { svc } = area(prisma);
    await expect(svc.deletePost('p1', 'attacker')).rejects.toBeInstanceOf(
      ForbiddenException,
    );
    expect(prisma.areaPost.delete).not.toHaveBeenCalled();
  });

  it('a comment can be deleted by its writer or the post author - not others', async () => {
    const comment = {
      id: 'c1',
      areaPostId: 'p1',
      authorId: 'writer',
      areaPost: { userId: 'owner' },
    };
    const prisma = {
      areaPostComment: {
        findUnique: jest.fn().mockResolvedValue(comment),
        delete: jest.fn(),
      },
    };
    const { svc } = area(prisma);
    await expect(svc.deleteComment('p1', 'c1', 'writer')).resolves.toEqual({
      success: true,
    });
    await expect(svc.deleteComment('p1', 'c1', 'owner')).resolves.toEqual({
      success: true,
    });
    await expect(
      svc.deleteComment('p1', 'c1', 'stranger'),
    ).rejects.toBeInstanceOf(ForbiddenException);
  });

  it('blocked users cannot comment on each other', async () => {
    const prisma = {
      areaPost: {
        findUnique: jest.fn().mockResolvedValue({ userId: 'owner' }),
      },
      areaPostComment: { create: jest.fn() },
    };
    const { svc } = area(prisma, undefined, true);
    await expect(
      svc.addComment('p1', 'blocked-user', 'hi'),
    ).rejects.toBeInstanceOf(ForbiddenException);
    expect(prisma.areaPostComment.create).not.toHaveBeenCalled();
  });
});

describe('reporting', () => {
  const reports = (prisma: object, storage = { deleteByUrls: jest.fn() }) =>
    new ReportsService(prisma as never, storage as never);

  it('must name exactly one thing', async () => {
    const svc = reports({});
    await expect(
      svc.create('u1', { reason: 'SPAM' } as never),
    ).rejects.toBeInstanceOf(BadRequestException);
    await expect(
      svc.create('u1', { reason: 'SPAM', postId: 'p', reelId: 'r' } as never),
    ).rejects.toBeInstanceOf(BadRequestException);
  });

  it('reels, stories and comments can be reported', async () => {
    const found = { findUnique: jest.fn().mockResolvedValue({ id: 'x' }) };
    const prisma = {
      reel: found,
      story: found,
      areaPostComment: found,
      reelComment: found,
      report: { create: jest.fn() },
    };
    const svc = reports(prisma);
    for (const target of ['reelId', 'storyId', 'commentId', 'reelCommentId']) {
      await svc.create('u1', {
        reason: 'CHILD_SAFETY',
        [target]: 'x',
      } as never);
    }
    expect(prisma.report.create).toHaveBeenCalledTimes(4);
  });

  it('a moderator takedown removes the reel, its files and every open report on it', async () => {
    const prisma = {
      report: {
        findUnique: jest
          .fn()
          .mockResolvedValue({ id: 'r1', reportedReelId: 'reel1' }),
        updateMany: jest.fn(),
      },
      reel: {
        findUnique: jest
          .fn()
          .mockResolvedValue({ id: 'reel1', videoUrl: 'https://m/v.mp4' }),
        delete: jest.fn(),
      },
    };
    const storage = { deleteByUrls: jest.fn() };
    await expect(
      reports(prisma, storage).removeReportedContent('r1'),
    ).resolves.toEqual({ removed: 'reel' });
    expect(prisma.reel.delete).toHaveBeenCalledWith({ where: { id: 'reel1' } });
    expect(storage.deleteByUrls).toHaveBeenCalledWith(['https://m/v.mp4']);
    expect(prisma.report.updateMany.mock.calls[0][0].where).toEqual({
      reportedReelId: 'reel1',
      status: 'OPEN',
    });
  });
});
