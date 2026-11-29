import { registerDecorator, type ValidationOptions } from 'class-validator';

/** Media uploaded before the move to R2 - only this app's own Cloudinary account. */
const LEGACY_MEDIA_PREFIXES = ['https://res.cloudinary.com/dhgiecip6/'];

function allowedHosts(): Set<string> {
  const hosts = new Set<string>();
  const configured = [
    process.env.R2_PUBLIC_BASE_URL,
    ...(process.env.MEDIA_ALLOWED_HOSTS ?? '').split(','),
  ];
  for (const value of configured) {
    if (!value?.trim()) continue;
    try {
      hosts.add(
        new URL(
          value.includes('://') ? value.trim() : `https://${value.trim()}`,
        ).hostname.toLowerCase(),
      );
    } catch {
      // ignore a malformed entry rather than rejecting every upload
    }
  }
  return hosts;
}

/**
 * True only for an https URL of a file in this app's own storage - the R2
 * bucket's public URL (R2_PUBLIC_BASE_URL, plus MEDIA_ALLOWED_HOSTS for e.g.
 * a custom domain) or the legacy Cloudinary account.
 *
 * Accepting any URL would let a post "image" point at an attacker's server,
 * which then sees the IP address of everyone who scrolls past it, and would
 * let people publish content that never went through the upload limits.
 */
export function isMediaUrl(value: unknown): boolean {
  if (typeof value !== 'string' || value.length > 2048) return false;
  let url: URL;
  try {
    url = new URL(value);
  } catch {
    return false;
  }
  if (url.protocol !== 'https:' || url.username || url.password) return false;
  if (LEGACY_MEDIA_PREFIXES.some((prefix) => value.startsWith(prefix)))
    return true;
  return allowedHosts().has(url.hostname.toLowerCase());
}

/** `@IsMediaUrl()` / `@IsMediaUrl({ each: true })` for arrays. See isMediaUrl. */
export function IsMediaUrl(options?: ValidationOptions) {
  return (object: object, propertyName: string) =>
    registerDecorator({
      name: 'isMediaUrl',
      target: object.constructor,
      propertyName,
      options: {
        message: `${propertyName} must be a file uploaded through NIKAT`,
        ...options,
      },
      validator: { validate: (value: unknown) => isMediaUrl(value) },
    });
}
