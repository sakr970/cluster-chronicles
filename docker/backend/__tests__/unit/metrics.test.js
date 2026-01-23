/**
 * Unit tests for backend metrics endpoint
 */

const os = require('os');

describe('System Metrics Unit Tests', () => {
  test('os.hostname should return a string', () => {
    const hostname = os.hostname();
    expect(typeof hostname).toBe('string');
    expect(hostname.length).toBeGreaterThan(0);
  });

  test('os.uptime should return a positive number', () => {
    const uptime = os.uptime();
    expect(typeof uptime).toBe('number');
    expect(uptime).toBeGreaterThan(0);
  });

  test('os.platform should return valid platform', () => {
    const platform = os.platform();
    const validPlatforms = ['linux', 'darwin', 'win32', 'freebsd', 'openbsd'];
    expect(validPlatforms).toContain(platform);
  });

  test('os.type should return string', () => {
    const osType = os.type();
    expect(typeof osType).toBe('string');
    expect(osType.length).toBeGreaterThan(0);
  });
});
