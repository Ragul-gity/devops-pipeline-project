const request = require('supertest');
const app = require('../server');

describe('DevOps Pipeline App', () => {
  describe('GET /', () => {
    it('should return welcome message', async () => {
      const response = await request(app).get('/');
      expect(response.status).toBe(200);
      expect(response.body.message).toBe('Welcome to DevOps Pipeline Demo Application');
      expect(response.body.version).toBe('1.0.0');
    });
  });

  describe('GET /health', () => {
    it('should return health status', async () => {
      const response = await request(app).get('/health');
      expect(response.status).toBe(200);
      expect(response.body.status).toBe('healthy');
      expect(response.body).toHaveProperty('timestamp');
      expect(response.body).toHaveProperty('uptime');
    });
  });

  describe('GET /user/:id', () => {
    it('should return user data for valid id', async () => {
      const response = await request(app).get('/user/123');
      expect(response.status).toBe(200);
      expect(response.body.message).toBe('User data retrieved');
      expect(response.body.userId).toBe('123');
    });
  });

  describe('GET /config', () => {
    it('should return configuration data', async () => {
      const response = await request(app).get('/config');
      expect(response.status).toBe(200);
      expect(response.body).toHaveProperty('database');
      expect(response.body).toHaveProperty('apiKeys');
    });
  });

  describe('GET /nonexistent', () => {
    it('should return 404 for non-existent routes', async () => {
      const response = await request(app).get('/nonexistent');
      expect(response.status).toBe(404);
      expect(response.body.error).toBe('Not Found');
    });
  });
});
