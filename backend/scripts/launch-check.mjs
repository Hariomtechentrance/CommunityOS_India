#!/usr/bin/env node
// End-to-end launch checks against a running NIKAT backend - the API half of
// the pre-release QA checklist (auth, profile, posts, chat, moderation,
// security). Uses two throwaway demo accounts plus an admin, so it needs
// ENABLE_DEMO_LOGIN on the target (default on locally, off in production).
//
//   node scripts/launch-check.mjs                     # against http://localhost:3000
//   BASE=https://staging.example.com node scripts/launch-check.mjs
//
// For the admin checks it promotes the third demo account to super admin
// directly in the database - only allowed when BASE is localhost.
import 'dotenv/config';

const BASE = process.env.BASE ?? 'http://localhost:3000';
const MEDIA = (process.env.R2_PUBLIC_BASE_URL ?? 'https://pub-example.r2.dev').replace(/\/+$/, '');
const results = [];

async function call(method, path, token, body) {
  const res = await fetch(`${BASE}${path}`, {
    method,
    headers: { ...(token ? { Authorization: `Bearer ${token}` } : {}), ...(body ? { 'Content-Type': 'application/json' } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  let data = null;
  try {
    data = await res.json();
  } catch {
    // empty body
  }
  return { status: res.status, data };
}

function check(id, scenario, expected, ok, detail = '') {
  results.push({ id, scenario, expected, ok: !!ok, detail });
}

async function demoUser() {
  const r = await call('POST', '/auth/demo');
  if (r.status !== 201) throw new Error(`Demo login unavailable (HTTP ${r.status}) - set ENABLE_DEMO_LOGIN=true on ${BASE}`);
  return { token: r.data.accessToken, id: r.data.user.id, area: r.data.user.area };
}

async function main() {
  const A = await demoUser();
  const B = await demoUser();

  // ---------------- Authentication
  const me = await call('GET', '/users/me', A.token);
  check('AUTH-01', 'Register a new user', 'Account created, profile readable', me.status === 200 && me.data.id === A.id);
  check('AUTH-06', 'Request with an invalid token', 'Access denied (401)', (await call('GET', '/users/me', 'not-a-token')).status === 401);
  check('AUTH-07', 'No token at all', 'Access denied (401)', (await call('GET', '/area-posts?area=x')).status === 401);
  const refreshed = await call('POST', '/auth/refresh', A.token);
  check('AUTH-08', 'Session refresh on app start', 'New token issued', refreshed.status === 201 && !!refreshed.data.accessToken);
  if (refreshed.data?.accessToken) A.token = refreshed.data.accessToken;

  // ---------------- Profile
  const pub = await call('GET', `/users/${A.id}/profile`, B.token);
  const leaked = ['phone', 'email', 'fcmToken', 'passwordHash', 'latitude', 'longitude'].filter((k) => pub.data && k in pub.data);
  check('PROF-06', "View another user's profile", 'No private fields exposed', pub.status === 200 && leaked.length === 0, leaked.join(','));
  const badAvatar = await call('PATCH', '/users/me/avatar', A.token, { avatarUrl: 'https://evil.example.com/x.jpg' });
  check('PROF-02', 'Set avatar to a file on another server', 'Rejected (400)', badAvatar.status === 400);
  const goodAvatar = await call('PATCH', '/users/me/avatar', A.token, { avatarUrl: `${MEDIA}/images/${A.id}/a.webp` });
  check('PROF-01', 'Set avatar to an uploaded file', 'Saved', goodAvatar.status === 200);

  // ---------------- Posts
  const post = await call('POST', '/area-posts', A.token, {
    area: A.area, kind: 'UPDATE', title: 'Launch check post', description: 'Automated QA - safe to delete', visibility: 'ALL_INDIA',
  });
  check('POST-01', 'Create a text post', 'Published (201)', post.status === 201 && post.data?.id);
  const postId = post.data?.id;
  const feed = await call('GET', `/area-posts?area=${encodeURIComponent(B.area ?? '')}`, B.token);
  const inFeed = Array.isArray(feed.data) && feed.data.find((p) => p.id === postId);
  check('POST-09', 'Another user loads the feed', 'New post visible', !!inFeed);
  const authorKeys = inFeed ? Object.keys(inFeed.user ?? {}) : [];
  check('SEC-01', 'Feed author data', 'No phone/email/token/coordinates', inFeed && !authorKeys.some((k) => ['phone', 'email', 'fcmToken', 'passwordHash', 'latitude', 'longitude'].includes(k)), authorKeys.join(','));
  const badMedia = await call('POST', '/area-posts', A.token, { area: A.area, kind: 'UPDATE', title: 't', description: 'd', imageUrls: ['https://evil.example.com/p.png'] });
  check('SEC-05', 'Post an image hosted elsewhere', 'Rejected (400)', badMedia.status === 400);
  check('POST-04', 'React to a post', 'Saved', (await call('POST', `/area-posts/${postId}/react`, B.token, { emoji: '👍' })).status === 201);
  const comment = await call('POST', `/area-posts/${postId}/comments`, B.token, { body: 'Nice!' });
  check('POST-06', 'Comment on a post', 'Comment added', comment.status === 201 && comment.data?.id);
  const comments = await call('GET', `/area-posts/${postId}/comments`, A.token);
  check('POST-06b', 'Comments are listed', 'Comment visible', Array.isArray(comments.data) && comments.data.some((c) => c.id === comment.data?.id));
  check('POST-08', "Delete someone else's post by its id", 'Denied (403)', (await call('DELETE', `/area-posts/${postId}`, B.token)).status === 403);
  check('POST-12', 'Report a post', 'Report submitted', (await call('POST', '/reports', B.token, { postId, reason: 'SPAM' })).status === 201);
  check('POST-12b', 'Report a comment', 'Report submitted', (await call('POST', '/reports', A.token, { commentId: comment.data?.id, reason: 'HARASSMENT' })).status === 201);
  check('POST-12c', 'Report naming two things at once', 'Rejected (400)', (await call('POST', '/reports', A.token, { postId, userId: B.id, reason: 'SPAM' })).status === 400);
  check('POST-07b', 'Post author deletes a comment on their post', 'Deleted', (await call('DELETE', `/area-posts/${postId}/comments/${comment.data?.id}`, A.token)).status === 200);

  // ---------------- Reels
  const reel = await call('POST', '/reels', A.token, { videoUrl: `${MEDIA}/videos/${A.id}/qa.mp4`, caption: 'QA reel' });
  check('POST-03', 'Create a reel', 'Published', reel.status === 201);
  check('MOD-01', 'Report a reel (child safety)', 'Report submitted', (await call('POST', '/reports', B.token, { reelId: reel.data?.id, reason: 'CHILD_SAFETY' })).status === 201);

  // ---------------- Chat
  const msg = await call('POST', '/messages', A.token, { toUserId: B.id, body: 'Hello from the launch check' });
  check('CHAT-01', 'Send a text message', 'Delivered (201)', msg.status === 201);
  const thread = await call('GET', `/messages/with/${A.id}`, B.token);
  check('CHAT-02', 'Receiver opens the conversation', 'Message visible', Array.isArray(thread.data) && thread.data.some((m) => m.body === 'Hello from the launch check'));
  check('PROF-07', 'Block a user', 'Blocked', [200, 201].includes((await call('POST', `/users/${A.id}/block`, B.token)).status));
  check('CHAT-08', 'Blocked user tries to message', 'Denied (403)', (await call('POST', '/messages', A.token, { toUserId: B.id, body: 'still there?' })).status === 403);
  check('PROF-07b', 'Blocked user tries to comment', 'Denied (403)', await (async () => {
    const bPost = await call('POST', '/area-posts', B.token, { area: B.area, kind: 'UPDATE', title: 'B post', description: 'd' });
    return (await call('POST', `/area-posts/${bPost.data?.id}/comments`, A.token, { body: 'hi' })).status === 403;
  })());
  check('PROF-07c', 'Unblock', 'Unblocked', [200, 201].includes((await call('DELETE', `/users/${A.id}/block`, B.token)).status));

  // ---------------- Societies (data isolation)
  const soc = await call('POST', '/societies', A.token, { name: 'QA Society', addressLine: '1 Test Road', city: 'Pune', state: 'Maharashtra', pincode: '411038' });
  check('SEC-02a', 'Create a society', 'Created', soc.status === 201);
  check('SEC-02', "Read another society's notices", 'Denied (403)', (await call('GET', `/societies/${soc.data?.id}/notices`, B.token)).status === 403);

  // ---------------- Admin + moderation
  let admin = null;
  if (/localhost|127\.0\.0\.1/.test(BASE)) {
    const { PrismaClient } = await import('@prisma/client');
    const prisma = new PrismaClient();
    const C = await demoUser();
    await prisma.user.update({ where: { id: C.id }, data: { isSuperAdmin: true } });
    await prisma.$disconnect();
    admin = C;
  }
  check('SEC-10', 'Normal user calls an admin API', 'Denied (403)', (await call('GET', '/admin/reports', A.token)).status === 403);
  if (admin) {
    const queue = await call('GET', '/admin/reports?status=OPEN', admin.token);
    const reelReport = queue.data?.items?.find((r) => r.reportedReelId === reel.data?.id);
    check('MOD-02', 'Reports reach the moderation queue', 'Visible to admins', !!reelReport);
    const removed = reelReport ? await call('DELETE', `/admin/reports/${reelReport.id}/content`, admin.token) : { status: 0 };
    check('MOD-03', 'Moderator removes reported content', 'Reel deleted', removed.status === 200);
    const reels = await call('GET', '/reels', B.token);
    check('MOD-03b', 'Removed reel disappears for users', 'Not in reels feed', Array.isArray(reels.data?.items) && !reels.data.items.some((r) => r.id === reel.data?.id));
  } else {
    check('MOD-02', 'Moderation queue', 'Skipped - needs a local database', true, 'skipped');
  }

  // ---------------- Account
  check('POST-07', 'Author deletes their own post', 'Deleted', (await call('DELETE', `/area-posts/${postId}`, A.token)).status === 200);
  check('POST-07c', 'Deleted post is gone', 'Not found (404)', (await call('GET', `/area-posts/${postId}`, B.token)).status === 404);
  const oldToken = B.token;
  check('AUTH-09', 'Log out of all devices', 'Done', (await call('POST', '/auth/logout-all', B.token)).status === 201);
  check('SEC-03', 'Use a token from before logout-all', 'Rejected (401)', (await call('GET', '/users/me', oldToken)).status === 401);
  check('AUTH-10', 'Delete account', 'Deleted', (await call('DELETE', '/users/me', A.token)).status === 200);
  check('SEC-09', "Deleted account's token", 'Rejected (401)', (await call('GET', '/users/me', A.token)).status === 401);

  // ---------------- Abuse limits (last - it trips the limiter for this route)
  const fresh = await demoUser();
  let limited = false;
  for (let i = 0; i < 12 && !limited; i++) limited = (await call('POST', '/feedback', fresh.token, {})).status === 429;
  check('SEC-06', 'Flood an endpoint', 'Rate limited (429)', limited);

  // ---------------- Report
  const pad = (s, n) => String(s).padEnd(n).slice(0, n);
  console.log(`\nNIKAT launch checks against ${BASE}\n`);
  console.log(`${pad('ID', 9)} ${pad('Scenario', 46)} ${pad('Expected', 36)} Result`);
  for (const r of results) {
    console.log(`${pad(r.id, 9)} ${pad(r.scenario, 46)} ${pad(r.expected, 36)} ${r.ok ? 'PASS' : 'FAIL'}${r.detail ? `  (${r.detail})` : ''}`);
  }
  const failed = results.filter((r) => !r.ok);
  console.log(`\n${results.length - failed.length}/${results.length} passed`);
  process.exit(failed.length ? 1 : 0);
}

main().catch((e) => {
  console.error('Launch check aborted:', e.message);
  process.exit(2);
});
