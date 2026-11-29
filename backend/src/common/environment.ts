/**
 * True on the deployed server. Render sets RENDER=true in every service
 * automatically; NODE_ENV=production covers any other host.
 */
export const isProduction = (): boolean =>
  process.env.RENDER === 'true' || process.env.NODE_ENV === 'production';

/**
 * Developer conveniences that must never be reachable on the live server
 * unless someone deliberately turns them on (e.g. a staging environment).
 */
export const flagEnabled = (name: string): boolean => {
  const value = process.env[name];
  if (value === 'true') return true;
  if (value === 'false') return false;
  return !isProduction();
};
