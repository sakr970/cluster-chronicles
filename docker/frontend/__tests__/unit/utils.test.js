const os = require('os');

describe('Frontend Unit Tests', () => {
  test('os.hostname should return a string', () => {
    const hostname = os.hostname();
    expect(hostname).toBeTruthy(); // Should not be empty/null/undefined
    expect(typeof hostname).toBe('string'); // Should be a string type
  });

  describe('Time calculation functions', () => {
    test('should correctly calculate hours from seconds', () => {
      const uptimeSeconds = 7265; // 2 hours, 1 minute, 5 seconds
      const hours = Math.floor(uptimeSeconds / 3600);
      expect(hours).toBe(2);
    });

    test('should correctly calculate remaining minutes', () => {
      const uptimeSeconds = 7265; // 2 hours, 1 minute, 5 seconds
      const minutes = Math.floor(uptimeSeconds / 60) % 60;
      expect(minutes).toBe(1);
    });
  });

  describe('Memory conversion', () => {
    test('should convert bytes to megabytes correctly', () => {
      const bytes = 1073741824; // 1 GB in bytes
      const megabytes = (bytes / 1024 / 1024).toFixed(0);
      expect(megabytes).toBe('1024'); // 1024 MB = 1 GB
    });

    test('should handle small memory values', () => {
      const bytes = 1048576; // 1 MB in bytes
      const megabytes = (bytes / 1024 / 1024).toFixed(0);
      expect(megabytes).toBe('1');
    });
  });

  test('should format JSON with proper indentation', () => {
    const testData = { hostname: 'test', cores: 4 };
    const formatted = JSON.stringify(testData, null, 2);

    expect(formatted).toContain('  '); // Should have 2-space indentation
    expect(formatted).toContain('hostname'); // Should contain keys
    expect(formatted).toContain('test'); // Should contain values
  });
});
