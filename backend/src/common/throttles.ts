import { Throttle } from '@nestjs/throttler';

// Per client IP (see `trust proxy` in main.ts), on top of the global
// 120/minute ceiling. Generous for a real person, tight enough that one
// account can't flood a neighbourhood with posts, comments or messages.

/** Creating something new that others will see (post, reel, story, job...). */
export const CreateThrottle = () =>
  Throttle({ default: { limit: 10, ttl: 60_000 } });

/** Comments, check-ins, applications - quicker back-and-forth. */
export const CommentThrottle = () =>
  Throttle({ default: { limit: 30, ttl: 60_000 } });

/** Chat messages and follows. */
export const MessageThrottle = () =>
  Throttle({ default: { limit: 60, ttl: 60_000 } });
