/**
 * The only user fields that may be sent to *other* users. Everything else on
 * a User row - phone, email, push token, home coordinates, firebase uid,
 * password hash, admin/suspension flags - stays server-side. Use these in
 * every `include`/`select` that returns somebody else's account; never
 * `user: true`.
 *
 * Phone numbers are never shared with other users - not even with members of
 * the same society, an employer you apply to, or a marketplace buyer. People
 * reach each other through in-app chat and calls instead, which need no number.
 */
export const PUBLIC_USER_SELECT = {
  id: true,
  name: true,
  username: true,
  avatarUrl: true,
  area: true,
  city: true,
  hideLikeCounts: true,
} as const;
