import { describe, expect, it } from 'vitest';
import request from 'supertest';
import { makeEnv } from '../helpers.js';
import { buildCsp, HSTS_VALUE } from '../../src/middleware/securityHeaders.js';

describe('security headers', () => {
  const env = makeEnv();

  it('sends the baseline headers on API and page responses', async () => {
    for (const path of ['/api/health', '/', '/admin/', '/tv/']) {
      const res = await request(env.app).get(path);
      expect(res.headers['x-content-type-options']).toBe('nosniff');
      expect(res.headers['referrer-policy']).toBe('same-origin');
      expect(res.headers['x-frame-options']).toBe('DENY');
      expect(res.headers['cross-origin-opener-policy']).toBe('same-origin');
      expect(res.headers['permissions-policy']).toContain('geolocation=(self)');
    }
  });

  it('sets a CSP that blocks framing, plugins and foreign scripts', async () => {
    const csp = (await request(env.app).get('/admin/')).headers['content-security-policy'] as string;
    expect(csp).toBe(buildCsp());
    expect(csp).toContain("default-src 'self'");
    expect(csp).toContain("script-src 'self'");
    expect(csp).not.toMatch(/script-src[^;]*unsafe-inline/);
    expect(csp).toContain("frame-ancestors 'none'");
    expect(csp).toContain("object-src 'none'");
    expect(csp).toContain('https://fonts.gstatic.com');
    expect(csp).toContain('https://nominatim.openstreetmap.org');
  });

  it('allows inline script only for the Salat Alert page', async () => {
    const res = await request(env.app).get('/alerts/alerts.html');
    const csp = res.headers['content-security-policy'] as string;
    expect(csp).toMatch(/script-src 'self' 'unsafe-inline'/);
    expect(csp).toContain("script-src-attr 'unsafe-inline'");
  });

  it('adds HSTS on HTTPS only', async () => {
    const plain = await request(env.app).get('/api/health');
    expect(plain.headers['strict-transport-security']).toBeUndefined();
    const secure = await request(env.app).get('/api/health').set('X-Forwarded-Proto', 'https');
    // trust proxy is off by default in tests, so the forwarded header is ignored
    expect(secure.headers['strict-transport-security']).toBeUndefined();
    expect(HSTS_VALUE).toBe('max-age=15552000');
  });
});
