/**
 * The only user fields that may be sent to *other* users. Everything else on
 * a User row - phone, email, push token, home coordinates, firebase uid,
 * password hash, admin/suspension flags - stays server-side. Use these in
 * every `include`/`select` that returns somebody else's account; never
 * `user: true`.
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

/**
 * PUBLIC_USER_SELECT plus the phone number - only for places where getting
 * in touch is the feature and the viewer is an approved member of the same
 * society (marketplace seller, society posts, membership admin, job
 * applicants for the job's poster).
 */
export const CONTACT_USER_SELECT = {
  ...PUBLIC_USER_SELECT,
  phone: true,
} as const;
