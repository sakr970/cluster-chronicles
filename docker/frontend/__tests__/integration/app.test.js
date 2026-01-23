const request = require('supertest');
const nock = require('nock'); // Mock HTTP requests
const express = require('express');
const axios = require('axios');
const os = require('os');

function createApp() {
  const app = express();

  app.get('/', async(req, res) => {
    try {
      const backendUrl = process.env.BACKEND_URL || 'http://app-server:5000/metrics';
      const response = await axios.get(backendUrl);
      const metrics = response.data;

      res.send(`
      <html>
        <head>
          <title>Infrastructure Metrics</title>
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <style>
            body { font-family: Arial, sans-serif; background: #f4f4f4; margin: 0; padding: 2em; }
            .container { background: #fff; border-radius: 8px; padding: 2em; max-width: 600px; margin: auto; box-shadow: 0 2px 8px #ccc; }
            h1 { color: #333; text-align: center; }
            .metrics { display: flex; flex-wrap: wrap; justify-content: space-between; }
            .metric {
              flex: 1 1 45%;
              background: #e3f2fd;
              margin: 1em 0.5em;
              padding: 1em;
              border-radius: 6px;
              box-shadow: 0 1px 4px #bbb;
              text-align: center;
              transition: transform 0.3s, box-shadow 0.3s;
              animation: fadeIn 1s;
            }
            .metric:hover {
              transform: scale(1.05);
              box-shadow: 0 4px 16px #90caf9;
            }
            @media (max-width: 600px) {
              .metrics { flex-direction: column; }
              .metric { flex: 1 1 100%; margin: 1em 0; }
            }
            @keyframes fadeIn {
              from { opacity: 0; transform: translateY(20px);}
              to { opacity: 1; transform: translateY(0);}
            }
            .raw { background: #f9fbe7; padding: 1em; border-radius: 4px; margin-top: 2em; font-size: 0.9em; }
          </style>
        </head>
        <body>
          <div class="container">
            <h1>Infrastructure Metrics</h1>
            <div class="metrics">
              <div class="metric"><strong>Frontend Hostname</strong><br>${os.hostname()}</div>
              <div class="metric"><strong>Backend Hostname</strong><br>${metrics.hostname}</div>
              <div class="metric"><strong>OS</strong><br>${metrics.os} (${metrics.platform})</div>
              <div class="metric"><strong>CPU</strong><br>${metrics.cpu} (${metrics.cores} cores)</div>
              <div class="metric"><strong>Memory</strong><br>${(metrics.totalmem / 1024 / 1024).toFixed(0)} MB total<br>${(metrics.freemem / 1024 / 1024).toFixed(0)} MB free</div>
              <div class="metric"><strong>Uptime</strong><br>${Math.floor(metrics.uptime / 3600)}h ${(Math.floor(metrics.uptime / 60) % 60)}m</div>
              <div class="metric"><strong>CPU Load</strong><br>${metrics.load.currentLoad.toFixed(1)}%</div>
            </div>
            <div class="raw">
              <details>
                <summary>Show raw data</summary>
                <pre>${JSON.stringify(metrics, null, 2)}</pre>
              </details>
            </div>
          </div>
        </body>
      </html>
  `);
    } catch (err) {
      res.status(500).send('Error fetching metrics from backend');
    }
  });

  return app;
}

describe('Frontend Integration Tests', () => {
  let app;
  beforeEach(() => {
    app = createApp();
  });

  afterEach(() => {
    nock.cleanAll();
  });

  describe('GET / with successful backend response', () => {
    test('should return 200 status code', async() => {
      // MOCK: Pretend the backend returns this data
      const mockMetrics = {
        hostname: 'backend-server',
        os: 'Linux',
        platform: 'linux',
        cpu: 'Intel Core i7',
        cores: 8,
        totalmem: 16777216000,
        freemem: 8388608000,
        uptime: 7265,
        load: { currentLoad: 45.3 }
      };

      // INTERCEPT: When frontend calls http://app-server:5000/metrics, return mockMetrics
      nock('http://app-server:5000')
        .get('/metrics')
        .reply(200, mockMetrics);

      // TEST: Make request to frontend
      const response = await request(app).get('/');

      // VERIFY: Should get 200 OK
      expect(response.status).toBe(200);
    });

    test('should return HTML content type', async() => {
      const mockMetrics = {
        hostname: 'backend-server',
        os: 'Linux',
        platform: 'linux',
        cpu: 'Intel Core i7',
        cores: 4,
        totalmem: 8388608000,
        freemem: 4194304000,
        uptime: 3600,
        load: { currentLoad: 25.5 }
      };

      nock('http://app-server:5000')
        .get('/metrics')
        .reply(200, mockMetrics);

      const response = await request(app).get('/');

      // VERIFY: Response should be HTML
      expect(response.headers['content-type']).toMatch(/html/);
    });

    test('should display backend hostname in HTML', async() => {
      const mockMetrics = {
        hostname: 'test-backend-hostname',
        os: 'Linux',
        platform: 'linux',
        cpu: 'AMD Ryzen',
        cores: 6,
        totalmem: 16777216000,
        freemem: 8388608000,
        uptime: 1234,
        load: { currentLoad: 12.7 }
      };

      nock('http://app-server:5000')
        .get('/metrics')
        .reply(200, mockMetrics);

      const response = await request(app).get('/');

      // VERIFY: HTML should contain the backend hostname
      expect(response.text).toContain('test-backend-hostname');
      expect(response.text).toContain('Backend Hostname');
    });

    test('should display formatted memory values', async() => {
      const mockMetrics = {
        hostname: 'backend',
        os: 'Linux',
        platform: 'linux',
        cpu: 'Intel',
        cores: 4,
        totalmem: 1073741824, // 1 GB
        freemem: 536870912, // 512 MB
        uptime: 100,
        load: { currentLoad: 10 }
      };

      nock('http://app-server:5000')
        .get('/metrics')
        .reply(200, mockMetrics);

      const response = await request(app).get('/');

      // VERIFY: Memory should be converted to MB
      expect(response.text).toContain('1024 MB total'); // 1GB = 1024MB
      expect(response.text).toContain('512 MB free');
    });

    test('should display formatted uptime', async() => {
      const mockMetrics = {
        hostname: 'backend',
        os: 'Linux',
        platform: 'linux',
        cpu: 'Intel',
        cores: 4,
        totalmem: 8388608000,
        freemem: 4194304000,
        uptime: 7265, // 2 hours, 1 minute, 5 seconds
        load: { currentLoad: 30 }
      };

      nock('http://app-server:5000')
        .get('/metrics')
        .reply(200, mockMetrics);

      const response = await request(app).get('/');

      // VERIFY: Uptime should be formatted as hours and minutes
      expect(response.text).toContain('2h 1m'); // 7265 seconds = 2h 1m
    });

    test('should display CPU load percentage', async() => {
      const mockMetrics = {
        hostname: 'backend',
        os: 'Linux',
        platform: 'linux',
        cpu: 'Intel',
        cores: 8,
        totalmem: 16777216000,
        freemem: 8388608000,
        uptime: 1000,
        load: { currentLoad: 67.89 }
      };

      nock('http://app-server:5000')
        .get('/metrics')
        .reply(200, mockMetrics);

      const response = await request(app).get('/');

      // VERIFY: CPU load should be rounded to 1 decimal
      expect(response.text).toContain('67.9%');
    });

    test('should include CSS styling', async() => {
      const mockMetrics = {
        hostname: 'backend',
        os: 'Linux',
        platform: 'linux',
        cpu: 'Intel',
        cores: 4,
        totalmem: 8388608000,
        freemem: 4194304000,
        uptime: 500,
        load: { currentLoad: 20 }
      };

      nock('http://app-server:5000')
        .get('/metrics')
        .reply(200, mockMetrics);

      const response = await request(app).get('/');

      // VERIFY: Should have CSS styles
      expect(response.text).toContain('<style>');
      expect(response.text).toContain('font-family: Arial');
      expect(response.text).toContain('.metric');
    });

    test('should include raw JSON data section', async() => {
      const mockMetrics = {
        hostname: 'backend',
        os: 'Linux',
        platform: 'linux',
        cpu: 'Intel',
        cores: 2,
        totalmem: 4194304000,
        freemem: 2097152000,
        uptime: 300,
        load: { currentLoad: 15 }
      };

      nock('http://app-server:5000')
        .get('/metrics')
        .reply(200, mockMetrics);

      const response = await request(app).get('/');

      // VERIFY: Should have expandable raw data
      expect(response.text).toContain('<details>');
      expect(response.text).toContain('Show raw data');
      expect(response.text).toContain('"hostname": "backend"');
    });
  });

  //  Test Suite: Backend failure handling

  describe('GET / with backend failure', () => {
    test('should return 500 when backend is unreachable', async() => {
      // MOCK: Pretend backend request fails
      nock('http://app-server:5000')
        .get('/metrics')
        .replyWithError('Connection refused');

      // TEST: Make request to frontend
      const response = await request(app).get('/');

      // VERIFY: Should return 500 error
      expect(response.status).toBe(500);
    });

    test('should display error message when backend fails', async() => {
      nock('http://app-server:5000')
        .get('/metrics')
        .replyWithError('Network error');

      const response = await request(app).get('/');

      // VERIFY: Should show user-friendly error message
      expect(response.text).toContain('Error fetching metrics from backend');
    });

    test('should return 500 when backend returns invalid data', async() => {
      // MOCK: Backend returns 500 error
      nock('http://app-server:5000')
        .get('/metrics')
        .reply(500, 'Internal Server Error');

      const response = await request(app).get('/');

      // VERIFY: Frontend should also return 500
      expect(response.status).toBe(500);
    });
  });
});
