const request = require('supertest');
const { app, server } = require('./index');

describe('Express App Tests', () => {
  afterAll((done) => {
    server.close(done);
  });

  test('GET / sollte Willkommensnachricht zurueckgeben', async () => {
    const response = await request(app).get('/');
    expect(response.statusCode).toBe(200);
    expect(response.body).toHaveProperty('message');
    expect(response.body.message).toContain('CI/CD Training');
  });

  test('GET /health sollte Status 200 zurueckgeben', async () => {
    const response = await request(app).get('/health');
    expect(response.statusCode).toBe(200);
    expect(response.body.status).toBe('healthy');
  });

  test('GET /about sollte App-Informationen zurueckgeben', async () => {
    const response = await request(app).get('/about');
    expect(response.statusCode).toBe(200);
    expect(response.body).toHaveProperty('app');
    expect(response.body.features).toBeInstanceOf(Array);
  });
});
