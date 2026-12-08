import { BadRequestException } from '@nestjs/common';

/**
 * End-to-end encrypted chat messages.
 *
 * Every app install (device) has its own X25519 key pair. The private key
 * never leaves the phone; the server only stores public keys (DeviceKey) and
 * hands them out so senders can encrypt.
 *
 * To send, the app picks a fresh random 256-bit message key, encrypts the
 * text with AES-256-GCM, and then "wraps" (encrypts) that message key once
 * for every device that should be able to read it - each of the recipient's
 * devices and each of the sender's own - using a key derived (HKDF-SHA256)
 * from X25519(sender device, that device). The server stores the result and
 * can't open it: it never sees a private key or a message key.
 *
 * Envelope, as stored in Message.e2e (all binary values base64):
 *   v   format version (1)
 *   sd  id of the sending device
 *   n   12-byte AES-GCM nonce for the text
 *   c   ciphertext of the text, followed by its 16-byte GCM tag
 *   k   { [deviceId]: { n: 12-byte nonce, k: wrapped 32-byte key + 16-byte tag } }
 *
 * The app's side (frontend/lib/core/e2e/e2e_crypto.dart) also binds the
 * sender and recipient ids into the GCM associated data, so the server
 * can't move a ciphertext into a different conversation without the
 * recipient's app rejecting it.
 */
export const E2E_VERSION = 1;

/** Devices per user that can receive messages at once (newest kept). */
export const MAX_ACTIVE_DEVICES = 5;

/** Longest text the app may encrypt (bytes of ciphertext + tag). */
const MAX_CIPHERTEXT_BYTES = 16 * 1024 + 16;

const NONCE_BYTES = 12;
const WRAPPED_KEY_BYTES = 32 + 16;
const PUBLIC_KEY_BYTES = 32;

export const DEVICE_ID_PATTERN = /^[A-Za-z0-9_-]{16,64}$/;
const BASE64_PATTERN = /^[A-Za-z0-9+/]*={0,2}$/;

export interface WrappedKey {
  n: string;
  k: string;
}

export interface E2eEnvelope {
  v: typeof E2E_VERSION;
  sd: string;
  n: string;
  c: string;
  k: Record<string, WrappedKey>;
}

/** Decoded length of a base64 string, or -1 when it isn't valid base64. */
export function base64Bytes(value: unknown): number {
  if (typeof value !== 'string' || value.length % 4 !== 0) return -1;
  if (!BASE64_PATTERN.test(value)) return -1;
  const padding = value.endsWith('==') ? 2 : value.endsWith('=') ? 1 : 0;
  return (value.length / 4) * 3 - padding;
}

export function isPublicKey(value: unknown): value is string {
  return base64Bytes(value) === PUBLIC_KEY_BYTES;
}

/**
 * Checks an envelope's shape and sizes - never its contents, which the
 * server can't read. Returns a clean copy holding only the known fields.
 */
export function parseEnvelope(raw: unknown): E2eEnvelope {
  const fail = (why: string): never => {
    throw new BadRequestException(`Invalid encrypted message: ${why}`);
  };
  if (!raw || typeof raw !== 'object' || Array.isArray(raw))
    fail('not an object');
  const env = raw as Record<string, unknown>;

  if (env.v !== E2E_VERSION) fail('unsupported version');
  if (typeof env.sd !== 'string' || !DEVICE_ID_PATTERN.test(env.sd))
    fail('bad sender device');
  if (base64Bytes(env.n) !== NONCE_BYTES) fail('bad nonce');
  const cBytes = base64Bytes(env.c);
  if (cBytes < 16 + 1 || cBytes > MAX_CIPHERTEXT_BYTES) fail('bad ciphertext');

  const keys = env.k;
  if (!keys || typeof keys !== 'object' || Array.isArray(keys))
    fail('missing keys');
  const entries = Object.entries(keys as Record<string, unknown>);
  if (entries.length === 0 || entries.length > MAX_ACTIVE_DEVICES * 2)
    fail('wrong number of keys');

  const k: Record<string, WrappedKey> = {};
  for (const [deviceId, wrapped] of entries) {
    if (!DEVICE_ID_PATTERN.test(deviceId)) fail('bad device id');
    const w = wrapped as Record<string, unknown> | null;
    if (!w || typeof w !== 'object') fail('bad wrapped key');
    if (base64Bytes(w!.n) !== NONCE_BYTES) fail('bad wrapped key nonce');
    if (base64Bytes(w!.k) !== WRAPPED_KEY_BYTES) fail('bad wrapped key');
    k[deviceId] = { n: w!.n as string, k: w!.k as string };
  }

  return {
    v: E2E_VERSION,
    sd: env.sd as string,
    n: env.n as string,
    c: env.c as string,
    k,
  };
}
