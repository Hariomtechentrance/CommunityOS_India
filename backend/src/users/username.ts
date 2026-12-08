/**
 * Rules for usernames people choose themselves (Instagram-style handles such
 * as "hariom_003" or "rahul.vlogs").
 *
 * Stored lowercase, so "Rahul_Vlogs" and "rahul_vlogs" are the same name and
 * the unique index on User.username keeps them from being taken twice.
 */
export const USERNAME_MIN = 3;
export const USERNAME_MAX = 30;

/** How often a username can be changed once the user has picked one. */
export const USERNAME_COOLDOWN_DAYS = 14;

export type UsernameProblem =
  | 'too_short'
  | 'too_long'
  | 'invalid_chars'
  | 'needs_letter'
  | 'bad_dots'
  | 'reserved';

/**
 * Names that would let someone pose as NIKAT, its staff, or an emergency
 * service / authority - or that clash with app routes.
 */
const RESERVED = new Set([
  'admin',
  'administrator',
  'root',
  'system',
  'support',
  'help',
  'helpdesk',
  'helpline',
  'official',
  'team',
  'staff',
  'moderator',
  'mod',
  'security',
  'safety',
  'verified',
  'police',
  'ambulance',
  'fire',
  'firebrigade',
  'sos',
  'emergency',
  'govt',
  'government',
  'gov',
  'bbmp',
  'bescom',
  'bwssb',
  'traffic',
  'cybercrime',
  'api',
  'www',
  'app',
  'me',
  'you',
  'settings',
  'login',
  'logout',
  'signup',
  'register',
  'home',
  'search',
  'explore',
  'reels',
  'messages',
  'profile',
  'null',
  'undefined',
  'everyone',
  'here',
  'anonymous',
  'someone',
]);

/** Brand names that may not appear anywhere in a username. */
const BRAND = ['nikat', 'niikat', 'nikkat'];

/** Lowercases and drops a leading "@" and surrounding spaces. */
export function normalizeUsername(raw: string): string {
  return raw.trim().replace(/^@+/, '').toLowerCase();
}

/** What's wrong with a (normalized) username, or null when it's allowed. */
export function usernameProblem(username: string): UsernameProblem | null {
  if (username.length < USERNAME_MIN) return 'too_short';
  if (username.length > USERNAME_MAX) return 'too_long';
  if (!/^[a-z0-9._]+$/.test(username)) return 'invalid_chars';
  if (!/[a-z]/.test(username)) return 'needs_letter';
  if (
    username.startsWith('.') ||
    username.endsWith('.') ||
    username.includes('..')
  ) {
    return 'bad_dots';
  }
  const bare = username.replace(/[._]/g, '');
  if (
    RESERVED.has(username) ||
    RESERVED.has(bare) ||
    BRAND.some((b) => bare.includes(b))
  ) {
    return 'reserved';
  }
  return null;
}

/** Variations to offer when a name is taken (checked for availability by the caller). */
export function usernameSuggestions(username: string): string[] {
  const base = username.slice(0, USERNAME_MAX - 4).replace(/[._]+$/, '');
  const digits = (n: number) =>
    String(Math.floor(Math.random() * 10 ** n)).padStart(n, '0');
  return [
    `${base}_${digits(2)}`,
    `${base}${digits(3)}`,
    `${base}.in`,
    `the.${base}`.slice(0, USERNAME_MAX),
    `${base}_${digits(3)}`,
    `real.${base}`.slice(0, USERNAME_MAX),
  ].filter((s, i, all) => usernameProblem(s) === null && all.indexOf(s) === i);
}
