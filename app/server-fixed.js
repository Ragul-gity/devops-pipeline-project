const express = require('express');
const bodyParser = require('body-parser');
const cors = require('cors');
const morgan = require('morgan');
const helmet = require('helmet');

const app = express();
const PORT = process.env.PORT || 3000;

// FIXED: Enable helmet for security headers
app.use(helmet({
    contentSecurityPolicy: {
        directives: {
            defaultSrc: ["'self'"],
            styleSrc: ["'self'", "'unsafe-inline'"],
            scriptSrc: ["'self'"],
            imgSrc: ["'self'", "data:", "https:"]
        }
    },
    hsts: {
        maxAge: 31536000,
        includeSubDomains: true,
        preload: true
    }
}));

// FIXED: CORS configured with specific origins
app.use(cors({
    origin: process.env.ALLOWED_ORIGINS?.split(',') || ['http://localhost:3000'],
    credentials: true,
    methods: ['GET', 'POST', 'PUT', 'DELETE'],
    allowedHeaders: ['Content-Type', 'Authorization']
}));

app.use(morgan('combined'));
app.use(bodyParser.json({ limit: '10mb' }));
app.use(bodyParser.urlencoded({ extended: true, limit: '10mb' }));

// Input validation middleware
const validateUserId = (req, res, next) => {
    const userId = req.params.id;
    if (!/^\d+$/.test(userId)) {
        return res.status(400).json({ 
            error: 'Invalid user ID format',
            message: 'User ID must be a positive integer'
        });
    }
    next();
};

// FIXED: Secure user endpoint with input validation
app.get('/user/:id', validateUserId, (req, res) => {
    const userId = req.params.id;
    
    // FIXED: Use parameterized query format (simulation)
    const query = 'SELECT * FROM users WHERE id = $1';
    
    res.json({
        message: 'User data retrieved securely',
        userId: userId,
        query: 'SELECT * FROM users WHERE id = $1', // Don't expose actual query
        timestamp: new Date().toISOString()
    });
});

// FIXED: Secure configuration endpoint
app.get('/config', (req, res) => {
    // Only return non-sensitive configuration
    res.json({
        application: {
            name: 'DevOps Pipeline Demo Application',
            version: process.env.APP_VERSION || '1.0.0',
            environment: process.env.NODE_ENV || 'development'
        },
        features: {
            healthCheck: true,
            metrics: true,
            security: true
        },
        endpoints: {
            health: '/health',
            user: '/user/:id'
        }
    });
});

// Root endpoint
app.get('/', (req, res) => {
    res.json({
        message: 'Welcome to DevOps Pipeline Demo Application',
        version: process.env.APP_VERSION || '1.0.0',
        status: 'running',
        security: 'enabled',
        endpoints: {
            health: '/health',
            user: '/user/:id',
            config: '/config'
        },
        timestamp: new Date().toISOString()
    });
});

// Health check endpoint
app.get('/health', (req, res) => {
    res.status(200).json({
        status: 'healthy',
        timestamp: new Date().toISOString(),
        uptime: process.uptime(),
        memory: {
            used: Math.round(process.memoryUsage().heapUsed / 1024 / 1024) + ' MB',
            total: Math.round(process.memoryUsage().heapTotal / 1024 / 1024) + ' MB'
        },
        version: process.env.APP_VERSION || '1.0.0'
    });
});

// Metrics endpoint for monitoring
app.get('/metrics', (req, res) => {
    const memUsage = process.memoryUsage();
    res.json({
        timestamp: new Date().toISOString(),
        uptime: process.uptime(),
        memory: {
            rss: memUsage.rss,
            heapTotal: memUsage.heapTotal,
            heapUsed: memUsage.heapUsed,
            external: memUsage.external
        },
        cpu: process.cpuUsage(),
        version: process.version,
        platform: process.platform,
        arch: process.arch
    });
});

// FIXED: Improved error handling middleware
app.use((err, req, res, next) => {
    // Log error securely (don't log sensitive information)
    const errorId = Math.random().toString(36).substr(2, 9);
    const logError = {
        id: errorId,
        message: err.message,
        stack: process.env.NODE_ENV === 'development' ? err.stack : undefined,
        timestamp: new Date().toISOString(),
        url: req.url,
        method: req.method
    };
    
    console.error('Error logged:', JSON.stringify(logError));
    
    // FIXED: Don't expose error details in production
    const isDevelopment = process.env.NODE_ENV === 'development';
    res.status(500).json({
        error: 'Internal server error',
        errorId: errorId,
        message: 'An error occurred while processing your request',
        ...(isDevelopment && { 
            details: err.message,
            stack: err.stack 
        })
    });
});

// 404 handler
app.use((req, res) => {
    res.status(404).json({
        error: 'Not Found',
        message: 'The requested resource was not found',
        path: req.path,
        method: req.method,
        timestamp: new Date().toISOString()
    });
});

// Graceful shutdown handling
process.on('SIGTERM', () => {
    console.log('SIGTERM received. Shutting down gracefully...');
    process.exit(0);
});

process.on('SIGINT', () => {
    console.log('SIGINT received. Shutting down gracefully...');
    process.exit(0);
});

const server = app.listen(PORT, () => {
    console.log(`✅ Server is running on port ${PORT}`);
    console.log(`🔒 Security features enabled`);
    console.log(`🌍 Environment: ${process.env.NODE_ENV || 'development'}`);
    console.log(`📊 Health check available at: http://localhost:${PORT}/health`);
});

// Handle server errors
server.on('error', (err) => {
    console.error('Server error:', err);
    process.exit(1);
});

module.exports = app;
