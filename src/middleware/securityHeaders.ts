import type { RequestHandler } from 'express';

/**
 * Browser security headers for every response.
 *
 * Content-Security-Policy lists exactly what the served pages load: their own scripts and styles,
 * Google Fonts for the Arabic face, and OpenStreetMap Nominatim for the admin location search.
 * The Salat Alert page under /alerts uses inline handlers, so it alone allows inline script.
 */
export const CSP_BASE = {
  'default-src': ["'self'"],
  'script-src': ["'self'"],
  'style-src': ["'self'", "'unsafe-inline'", 'https://fonts.googleapis.com'],
  'font-src': ["'self'", 'https://fonts.gstatic.com'],
  'img-src': ["'self'", 'data:', 'blob:'],
  'connect-src': ["'self'", 'https://nominatim.openstreetmap.org'],
  'manifest-src': ["'self'"],
  'worker-src': ["'self'"],
  'object-src': ["'none'"],
  'base-uri': ["'none'"],
  'form-action': ["'self'"],
  'frame-ancestors': ["'none'"],
} as const;

export function buildCsp(opts: { inlineScript?: boolean } = {}): string {
  return Object.entries(CSP_BASE)
    .map(([directive, sources]) => {
      const list: string[] = [...sources];
      if (directive === 'script-src' && opts.inlineScript) list.push("'unsafe-inline'");
      return `${directive} ${list.join(' ')}`;
    })
    .join('; ');
}

const CSP_DEFAULT = buildCsp();
const CSP_ALERTS = `${buildCsp({ inlineScript: true })}; script-src-attr 'unsafe-inline'`;

/** Six months. Sent only on HTTPS responses, never on the plain-HTTP TV paths. */
export const HSTS_VALUE = 'max-age=15552000';

export function securityHeaders(): RequestHandler {
  return (req, res, next) => {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('Referrer-Policy', 'same-origin');
    res.setHeader('X-Frame-Options', 'DENY');
    res.setHeader('Cross-Origin-Opener-Policy', 'same-origin');
    res.setHeader('Permissions-Policy', 'camera=(), microphone=(), payment=(), geolocation=(self)');
    res.setHeader('Content-Security-Policy', /^\/alerts(\/|$)/.test(req.path) ? CSP_ALERTS : CSP_DEFAULT);
    if (req.secure) res.setHeader('Strict-Transport-Security', HSTS_VALUE);
    next();
  };
}
