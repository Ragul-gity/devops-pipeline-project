const express = require('express');
const bodyParser = require('body-parser');
const cors = require('cors');
const morgan = require('morgan');

const app = express();
const PORT = process.env.PORT || 3000;

// VULNERABILITY 1: Missing helmet for security headers
// app.use(helmet()); // This should be uncommented for security

// VULNERABILITY 2: CORS configured to allow all origins
app.use(cors({
    origin: '*', // This is a security vulnerability - should be specific origins
    credentials: true
}));

app.use(morgan('combined'));
app.use(bodyParser.json());
app.use(bodyParser.urlencoded({ extended: true }));

// VULNERABILITY 3: Potential SQL injection (simulated)
app.get('/user/:id', (req, res) => {
    const userId = req.params.id;
    // This simulates a SQL injection vulnerability
    const query = `SELECT * FROM users WHERE id = ${userId}`; // Direct interpolation - vulnerable
    
    res.json({
        message: 'User data retrieved',
        query: query,
        userId: userId
    });
});

// VULNERABILITY 4: Sensitive information exposure
app.get('/config', (req, res) => {
    res.json({
        database: {
            host: 'localhost',
            username: 'admin',
            password: 'admin123', // Hardcoded password - security vulnerability
            port: 5432
        },
        apiKeys: {
            secret: 'super-secret-key-123', // Exposed API key
            jwt: 'jwt-secret-key'
        }
    });
});

// Root endpoint
app.get('/', (req, res) => {
    res.json({
        message: 'Welcome to DevOps Pipeline Demo Application',
        version: '1.0.0',
        status: 'running',
        endpoints: {
            health: '/health',
            user: '/user/:id',
            config: '/config'
        }
    });
});

// Health check endpoint
app.get('/health', (req, res) => {
    res.status(200).json({
        status: 'healthy',
        timestamp: new Date().toISOString(),
        uptime: process.uptime()
    });
});

// Error handling middleware
app.use((err, req, res, next) => {
    console.error(err.stack);
    res.status(500).json({
        error: 'Something went wrong!',
        details: err.message // VULNERABILITY 5: Exposing error details in production
    });
});

// 404 handler
app.use((req, res) => {
    res.status(404).json({
        error: 'Not Found',
        path: req.path
    });
});

app.listen(PORT, () => {
    console.log(`Server is running on port ${PORT}`);
    console.log(`Environment: ${process.env.NODE_ENV || 'development'}`);
});

module.exports = app;
