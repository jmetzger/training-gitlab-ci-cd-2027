const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;

app.get('/', (req, res) => {
  res.json({
    message: 'Willkommen zur CI/CD Training App!',
    version: '1.0.0',
    timestamp: new Date().toISOString()
  });
});

app.get('/health', (req, res) => {
  res.status(200).json({ status: 'healthy' });
});

app.get('/about', (req, res) => {
  res.json({
    app: 'Simple Express App',
    purpose: 'CI/CD Training mit GitLab',
    features: ['Build', 'Test', 'Code Quality']
  });
});

const server = app.listen(PORT, () => {
  console.log(`Server laeuft auf Port ${PORT}`);
});

module.exports = { app, server };
