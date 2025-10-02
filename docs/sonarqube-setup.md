# SonarQube Setup and Configuration Guide

## Initial SonarQube Setup

### 1. Access SonarQube
After the EC2 instance is provisioned and SonarQube is installed:
1. Access SonarQube at: `http://<sonarqube-public-ip>:9000`
2. Default credentials: `admin/admin`
3. You'll be prompted to change the password on first login

### 2. Create Project

#### Manual Project Creation
1. Click **Create Project**
2. Select **Manually**
3. Project settings:
   - **Project key**: `devops-pipeline-app`
   - **Display name**: `DevOps Pipeline Demo Application`
4. Click **Set Up**

#### Choose Analysis Method
1. Select **With Jenkins**
2. Choose **Other (for JS, Python, PHP, Go, etc.)**

### 3. Generate Authentication Token

1. Go to **My Account** → **Security**
2. Generate new token:
   - **Name**: `jenkins-pipeline`
   - **Type**: `User Token`
   - **Expires**: Choose appropriate expiration
3. **Copy the token** - you'll need it for Jenkins configuration

### 4. Configure Quality Gates

#### Default Quality Gate
SonarQube comes with a default "Sonar way" quality gate that includes:
- **Coverage**: >= 80%
- **Duplicated Lines**: <= 3%
- **Maintainability Rating**: A
- **Reliability Rating**: A
- **Security Rating**: A
- **Security Hotspots Reviewed**: >= 100%

#### Custom Quality Gate (Optional)
1. Go to **Quality Gates**
2. Click **Create**
3. Name: `DevOps Pipeline Quality Gate`
4. Add conditions:

**Coverage Conditions:**
- **Coverage** on New Code is less than `80%`
- **Line Coverage** on New Code is less than `80%`
- **Branch Coverage** on New Code is less than `70%`

**Duplications:**
- **Duplicated Lines (%)** on New Code is greater than `3%`

**Issues:**
- **Issues** on New Code is greater than `0`
- **New Vulnerabilities** is greater than `0`
- **New Bugs** is greater than `0`
- **New Code Smells** is greater than `5`

**Ratings:**
- **Maintainability Rating** on New Code is worse than `A`
- **Reliability Rating** on New Code is worse than `A`
- **Security Rating** on New Code is worse than `A`

**Security:**
- **Security Hotspots Reviewed** on New Code is less than `100%`
- **New Security Hotspots** is greater than `0`

#### Assign Quality Gate to Project
1. Go to **Projects** → **devops-pipeline-app**
2. Go to **Project Settings** → **Quality Gate**
3. Select your custom quality gate or use "Sonar way"

### 5. Configure Webhooks (for Jenkins Integration)

1. Go to **Administration** → **Configuration** → **Webhooks**
2. Click **Create**
3. Webhook settings:
   - **Name**: `Jenkins Webhook`
   - **URL**: `http://<jenkins-ip>:8080/sonarqube-webhook/`
   - **Secret**: (optional, for security)

### 6. SonarQube Scanner Configuration

The pipeline uses SonarQube Scanner with these key parameters:
- **Project Key**: `devops-pipeline-app`
- **Sources**: `.` (current directory)
- **Exclusions**: `node_modules/**,coverage/**,__tests__/**`
- **Test Paths**: `__tests__`
- **Coverage Reports**: `coverage/lcov.info`

## Quality Gate Analysis

### Initial Run (Should Fail)
The application contains intentional vulnerabilities that should cause the quality gate to fail:

1. **Security Vulnerabilities**:
   - Missing security headers (Helmet not configured)
   - CORS misconfiguration (allows all origins)
   - Hardcoded secrets in code
   - SQL injection vulnerability simulation
   - Sensitive information exposure

2. **Code Smells**:
   - Console.log statements
   - Hardcoded passwords
   - Unrestricted CORS policy

### Fixing Vulnerabilities

#### 1. Enable Helmet for Security Headers
```javascript
const helmet = require('helmet');
app.use(helmet());
```

#### 2. Fix CORS Configuration
```javascript
app.use(cors({
    origin: process.env.ALLOWED_ORIGINS?.split(',') || ['http://localhost:3000'],
    credentials: true
}));
```

#### 3. Remove Hardcoded Secrets
```javascript
// Replace hardcoded values with environment variables
const config = {
    database: {
        host: process.env.DB_HOST || 'localhost',
        username: process.env.DB_USER || 'user',
        password: process.env.DB_PASSWORD || '', // From secure source
        port: process.env.DB_PORT || 5432
    }
};
```

#### 4. Fix SQL Injection Vulnerability
```javascript
// Use parameterized queries instead of string interpolation
app.get('/user/:id', (req, res) => {
    const userId = req.params.id;
    // Validate input
    if (!/^\d+$/.test(userId)) {
        return res.status(400).json({ error: 'Invalid user ID' });
    }
    
    const query = `SELECT * FROM users WHERE id = $1`; // Parameterized query
    res.json({
        message: 'User data retrieved',
        userId: userId
    });
});
```

#### 5. Remove Sensitive Information Exposure
```javascript
// Remove or secure sensitive endpoints
app.get('/config', (req, res) => {
    // Only return non-sensitive configuration
    res.json({
        version: process.env.APP_VERSION || '1.0.0',
        environment: process.env.NODE_ENV || 'development',
        features: {
            healthCheck: true,
            metrics: true
        }
    });
});
```

#### 6. Improve Error Handling
```javascript
app.use((err, req, res, next) => {
    console.error(err.stack);
    
    // Don't expose error details in production
    const isDevelopment = process.env.NODE_ENV === 'development';
    res.status(500).json({
        error: 'Something went wrong!',
        ...(isDevelopment && { details: err.message })
    });
});
```

### Second Run (Should Pass)
After fixing the vulnerabilities, the quality gate should pass with:
- ✅ No security vulnerabilities
- ✅ No security hotspots
- ✅ Improved code quality
- ✅ Better maintainability rating

## Monitoring and Reports

### SonarQube Dashboard
Access detailed reports at:
- **Overview**: `http://<sonarqube-ip>:9000/dashboard?id=devops-pipeline-app`
- **Issues**: `http://<sonarqube-ip>:9000/project/issues?id=devops-pipeline-app`
- **Security**: `http://<sonarqube-ip>:9000/security_hotspots?id=devops-pipeline-app`
- **Coverage**: `http://<sonarqube-ip>:9000/component_measures?id=devops-pipeline-app&metric=coverage`

### Key Metrics to Monitor
1. **Coverage**: Percentage of code covered by tests
2. **Duplications**: Percentage of duplicated code
3. **Issues**: Total number of bugs, vulnerabilities, and code smells
4. **Technical Debt**: Time estimated to fix all issues
5. **Security Rating**: Overall security assessment (A-E)
6. **Maintainability Rating**: Code maintainability assessment (A-E)

### Pipeline Integration
The Jenkins pipeline will:
1. Run SonarQube analysis
2. Wait for quality gate result
3. Fail the build if quality gate fails
4. Continue deployment if quality gate passes
5. Send notifications about quality gate status

## Troubleshooting

### Common Issues

1. **SonarQube not accessible**:
   - Check if container is running: `sudo docker ps`
   - Check logs: `sudo docker logs sonarqube`
   - Verify firewall rules

2. **Quality gate timeout**:
   - Increase timeout in Jenkins pipeline
   - Check SonarQube server performance
   - Verify webhook configuration

3. **Analysis fails**:
   - Check project key matches
   - Verify authentication token
   - Check source code exclusions

4. **Coverage reports not found**:
   - Ensure tests run before SonarQube analysis
   - Check coverage report path
   - Verify Jest configuration generates LCOV reports

### Useful Commands

```bash
# Check SonarQube status
sudo docker-compose ps

# View SonarQube logs
sudo docker logs sonarqube

# Restart SonarQube
cd /opt/sonarqube
sudo docker-compose restart

# Check database connection
sudo docker exec sonarqube-db psql -U sonar -d sonar -c "\l"
```
