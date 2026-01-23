const express = require('express'); // import express
const si = require('systeminformation'); // import system information
const os = require('os'); // node build-in os module
const client = require('prom-client'); // npm install prom-client
const winston = require('winston'); // import winston for logging

// Configure winston logger
const logger = winston.createLogger({
  level: 'info',
  format: winston.format.json(),
  transports: [
    new winston.transports.Console()
  ]
});

const app = express();
const PORT = 5000; // port listen on

const register = new client.Registry();

client.collectDefaultMetrics({
  register,
  prefix: 'backend_' // Prefix all default metrics
});

// Counter: Total HTTP requests
const httpRequestsTotal = new client.Counter({
  name: 'http_request_total',
  help: 'Total number of HTTP requests',
  labelNames: ['method', 'route', 'status_code'],
  registers: [register]
});

// Histogram: Request duration
const httpRequestDuration = new client.Histogram({
  name: 'http_request_duration_seconds',
  help: 'Duration of HTTP requests in seconds',
  labelNames: ['method', 'route', 'status_code'],
  buckets: [0.01, 0.05, 0.1, 0.5, 1, 2, 5],
  registers: [register]
});

// Gauge: active connections
const activeConnections = new client.Gauge({
  name: 'active_connections',
  help: 'Number of active connection',
  registers: [register]
});

// Middleware to track metrics
app.use((req, res, next) => {
  const start = Date.now();
  activeConnections.inc();

  res.on('finish', () => {
    const duration = (Date.now() - start) / 1000;
    const route = req.route?.path || req.path;

    httpRequestsTotal.labels(req.method, route, res.statusCode).inc();
    httpRequestDuration.labels(req.method, route, res.statusCode).observe(duration);
    activeConnections.dec();

    // Log request details
    logger.info('HTTP request', {
      method: req.method,
      path: req.path,
      route,
      statusCode: res.statusCode,
      duration,
      ip: req.ip,
      userAgent: req.get('user-agent')
    });
  });

  next();
});

// Logging middleware
app.use((req, res, next) => {
  logger.info('Incoming request', {
    method: req.method,
    path: req.path,
    ip: req.ip,
    userAgent: req.get('User-Agent')
  });
  next();
});

app.get('/check', (req, res) => {
  logger.info('Health check endpoint called');
  res.send('Backend is running');
});

app.get('/metrics', async(req, res) => {
  logger.info('Metrics scraped by Prometheus');
  res.setHeader('Content-Type', register.contentType);
  res.send(await register.metrics());
});

app.get('/metrics-old', async (req, res) => {
  logger.info('Legacy metrics endpoint accessed');
  // gather system info
  const mem = await si.mem();
  const cpu = await si.cpu();
  res.json({
    hostname: os.hostname(),
    os: os.type(),
    platform: os.platform(),
    uptime: os.uptime(),
    totalmem: mem.total,
    freemem: mem.free,
    cpu: `${cpu.manufacturer} ${cpu.brand}`,
    cores: cpu.cores,
    load: await si.currentLoad()
  });
});

// Server startup with logger
if (process.env.NODE_ENV !== 'test') {
  app.listen(PORT, () => {
    logger.info(`Backend listening on port ${PORT}`);
  });
}

// Error handling middleware (add at end)
app.use((err, req, res, next) => {
  logger.error('Application error', {
    error: err.message,
    stack: err.stack,
    method: req.method,
    path: req.path
  });
  res.status(500).json({ error: 'Internal server error' });
});

// Export app for testing
module.exports = app;
