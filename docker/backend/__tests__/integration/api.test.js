/**
 * Integration tests for backend API endpoints
 */

const request = require('supertest');
const app = require('../../index');

describe('Backend API Integration Tests', () => {
  describe('GET /metrics-old', () => {
    test('should return 200 status code', async() => {
      const response = await request(app).get('/metrics-old');
      expect(response.statusCode).toBe(200);
    });

    test('should return JSON content type', async() => {
      const response = await request(app).get('/metrics-old');
      expect(response.headers['content-type']).toMatch(/json/);
    });

    test('should return valid metrics object', async() => {
      const response = await request(app).get('/metrics-old');
      const metrics = response.body;

      expect(metrics).toHaveProperty('hostname');
      expect(metrics).toHaveProperty('os');
      expect(metrics).toHaveProperty('platform');
      expect(metrics).toHaveProperty('uptime');
      expect(metrics).toHaveProperty('totalmem');
      expect(metrics).toHaveProperty('cpu');
      expect(metrics).toHaveProperty('cores');
      expect(metrics).toHaveProperty('load');
    });

    test('metrics should have correct data types', async() => {
      const response = await request(app).get('/metrics-old');
      const metrics = response.body;

      expect(typeof metrics.hostname).toBe('string');
      expect(typeof metrics.os).toBe('string');
      expect(typeof metrics.platform).toBe('string');
      expect(typeof metrics.uptime).toBe('number');
      expect(typeof metrics.totalmem).toBe('number');
      expect(typeof metrics.cpu).toBe('string');
      expect(typeof metrics.cores).toBe('number');
      expect(typeof metrics.load).toBe('object');
    });

    test('uptime should be positive number', async() => {
      const response = await request(app).get('/metrics-old');
      expect(response.body.uptime).toBeGreaterThan(0);
    });

    test('cores should be at least 1', async() => {
      const response = await request(app).get('/metrics-old');
      expect(response.body.cores).toBeGreaterThanOrEqual(1);
    });
  });

  describe('GET /check', () => {
    test('should return 200 status code', async() => {
      const response = await request(app).get('/check');
      expect(response.statusCode).toBe(200);
    });

    test('should return correct message', async() => {
      const response = await request(app).get('/check');
      expect(response.text).toBe('Backend is running');
    });
  });

  describe('GET /invalid-endpoint', () => {
    test('should return 404 for non-existent route', async() => {
      const response = await request(app).get('/invalid-endpoint');
      expect(response.statusCode).toBe(404);
    });
  });
});
