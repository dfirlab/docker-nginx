# Security-Hardened NGINX Docker Container

A production-ready, security-hardened NGINX Docker container optimized for TLS proxy and self-hosted applications. This container follows security best practices and includes comprehensive protection against common web vulnerabilities.

## Features

### Security Hardening

- **Alpine Linux Base**: Minimal attack surface with small footprint
- **Non-Root User**: Runs as unprivileged user (UID 101)
- **Security Headers**: CSP, HSTS, X-Frame-Options, and more
- **Modern TLS**: TLSv1.2 and TLSv1.3 only with secure cipher suites
- **Rate Limiting**: Built-in DDoS protection and brute force prevention
- **OCSP Stapling**: Enhanced privacy and performance
- **Security Capabilities**: Minimal Linux capabilities (drops ALL, adds only necessary)
- **Read-Only Filesystem**: Optional read-only root filesystem support
- **No New Privileges**: Prevents privilege escalation

### Configuration Features

- **Reverse Proxy**: Secure proxying to backend applications
- **Load Balancing**: Support for multiple backend servers
- **WebSocket Support**: Full WebSocket proxy capabilities
- **HTTP/2 Support**: Modern HTTP/2 protocol
- **Gzip Compression**: Optimized content delivery
- **Logging**: Detailed and structured logging
- **Health Checks**: Built-in health check endpoints

### Performance Optimizations

- **Worker Process Tuning**: Auto-configured based on CPU cores
- **Connection Pooling**: Keep-alive connections to backends
- **Buffer Optimization**: Tuned buffer sizes for performance
- **SSL Session Caching**: Optimized TLS handshake performance

## Quick Start

### 1. Clone and Setup

```bash
git clone <repository-url>
cd docker-nginx
cp .env.example .env
```

### 2. Generate SSL Certificates (Development)

For development/testing, generate self-signed certificates:

```bash
chmod +x scripts/generate-self-signed-cert.sh
./scripts/generate-self-signed-cert.sh yourdomain.com
```

**For production**: Use Let's Encrypt or a trusted Certificate Authority.

### 3. Configure Your Proxy

Copy and customize an example configuration:

```bash
cd nginx/conf.d
cp example-https-proxy.conf.disabled myapp.conf
# Edit myapp.conf with your domain and backend details
```

### 4. Build and Run

```bash
docker-compose up -d
```

## Directory Structure

```
docker-nginx/
├── Dockerfile                          # Security-hardened container definition
├── docker-compose.yml                  # Compose configuration with security settings
├── docker-entrypoint.sh               # Entrypoint with security checks
├── .dockerignore                      # Build exclusions
├── .env.example                       # Environment configuration template
│
├── nginx/
│   ├── nginx.conf                     # Main NGINX configuration
│   │
│   ├── conf.d/                        # Server block configurations
│   │   ├── example-https-proxy.conf.disabled
│   │   ├── example-websocket.conf.disabled
│   │   └── example-load-balancer.conf.disabled
│   │
│   ├── includes/                      # Reusable configuration snippets
│   │   ├── ssl.conf                   # TLS/SSL configuration
│   │   ├── security-headers.conf      # Security headers
│   │   ├── proxy.conf                 # Proxy settings
│   │   └── rate-limit.conf           # Rate limiting rules
│   │
│   └── ssl/                           # SSL certificates directory
│       └── .gitkeep
│
└── scripts/
    └── generate-self-signed-cert.sh   # Certificate generation utility
```

## Configuration Guide

### Basic Reverse Proxy

Create a new server configuration in `nginx/conf.d/`:

```nginx
server {
    listen 443 ssl http2;
    server_name example.com;

    ssl_certificate /etc/nginx/ssl/example.com/fullchain.pem;
    ssl_certificate_key /etc/nginx/ssl/example.com/privkey.pem;

    include /etc/nginx/includes/ssl.conf;
    include /etc/nginx/includes/security-headers.conf;

    location / {
        include /etc/nginx/includes/proxy.conf;
        proxy_pass http://backend:8080;
    }
}
```

### Rate Limiting

Apply different rate limits to different endpoints:

```nginx
location /api/ {
    limit_req zone=api burst=50 nodelay;
    include /etc/nginx/includes/proxy.conf;
    proxy_pass http://backend:8080;
}

location /login {
    limit_req zone=login burst=3 nodelay;
    include /etc/nginx/includes/proxy.conf;
    proxy_pass http://backend:8080;
}
```

### WebSocket Proxy

```nginx
location /ws {
    include /etc/nginx/includes/proxy.conf;
    proxy_pass http://websocket-backend:8080;
    proxy_read_timeout 3600s;
    proxy_send_timeout 3600s;
}
```

### Load Balancing

```nginx
upstream backend_servers {
    least_conn;
    server backend1:8080 max_fails=3 fail_timeout=30s;
    server backend2:8080 max_fails=3 fail_timeout=30s;
    keepalive 32;
}

location / {
    include /etc/nginx/includes/proxy.conf;
    proxy_pass http://backend_servers;
}
```

## Security Features Explained

### TLS/SSL Configuration

- **Protocols**: TLSv1.2 and TLSv1.3 only
- **Ciphers**: Modern cipher suites (ECDHE, AES-GCM, ChaCha20)
- **OCSP Stapling**: Enabled for privacy and performance
- **Session Tickets**: Disabled for forward secrecy
- **HSTS**: HTTP Strict Transport Security with preload

### Security Headers

| Header | Value | Purpose |
|--------|-------|---------|
| Strict-Transport-Security | max-age=31536000; includeSubDomains; preload | Force HTTPS |
| X-Frame-Options | SAMEORIGIN | Prevent clickjacking |
| X-Content-Type-Options | nosniff | Prevent MIME sniffing |
| X-XSS-Protection | 1; mode=block | XSS filter |
| Content-Security-Policy | Restrictive policy | XSS/injection protection |
| Referrer-Policy | strict-origin-when-cross-origin | Control referrer leakage |
| Permissions-Policy | Restrictive policy | Control browser features |

### Rate Limiting Zones

| Zone | Rate | Use Case |
|------|------|----------|
| general | 10 req/s | General traffic |
| api | 30 req/s | API endpoints |
| login | 5 req/min | Authentication endpoints |

### Container Security

- Runs as non-root user (UID 101)
- Minimal Linux capabilities
- No new privileges flag
- Resource limits (CPU/memory)
- Temporary filesystems for writable paths
- Optional read-only root filesystem

## Production Deployment

### SSL Certificates with Let's Encrypt

For production, use Let's Encrypt:

```bash
# Install certbot
apt-get install certbot

# Generate certificates
certbot certonly --standalone \
  -d example.com \
  -d www.example.com \
  --email admin@example.com \
  --agree-tos

# Copy certificates to NGINX directory
cp /etc/letsencrypt/live/example.com/* nginx/ssl/example.com/
```

### Environment Variables

Configure via `.env` file:

```bash
TZ=UTC
DOMAIN=example.com
BACKEND_HOST=backend
BACKEND_PORT=8080
CPU_LIMIT=2.0
MEMORY_LIMIT=512M
```

### Monitoring and Logging

Logs are stored in Docker volume `nginx_logs`:

```bash
# View access logs
docker-compose logs -f nginx

# View specific log file
docker exec -it nginx-secure-proxy tail -f /var/log/nginx/access.log

# View error logs
docker exec -it nginx-secure-proxy tail -f /var/log/nginx/error.log
```

### Health Checks

Built-in health check endpoint:

```bash
curl http://localhost/health
# Response: healthy
```

### Updating Configuration

1. Update configuration files in `nginx/conf.d/`
2. Test configuration:
   ```bash
   docker exec nginx-secure-proxy nginx -t
   ```
3. Reload NGINX:
   ```bash
   docker exec nginx-secure-proxy nginx -s reload
   ```

## Security Best Practices

### DO

- ✅ Use strong SSL/TLS certificates from trusted CA
- ✅ Enable HSTS with includeSubDomains
- ✅ Keep NGINX and Alpine packages updated
- ✅ Use rate limiting on sensitive endpoints
- ✅ Monitor logs for suspicious activity
- ✅ Restrict access to admin endpoints by IP
- ✅ Use environment variables for secrets
- ✅ Enable resource limits in production
- ✅ Regular security audits and updates

### DON'T

- ❌ Use self-signed certificates in production
- ❌ Expose NGINX status page publicly
- ❌ Run as root user
- ❌ Disable security headers
- ❌ Use weak SSL/TLS configurations
- ❌ Store secrets in configuration files
- ❌ Skip security updates
- ❌ Disable rate limiting

## Troubleshooting

### Certificate Errors

```bash
# Check certificate validity
openssl x509 -in nginx/ssl/example.com/fullchain.pem -noout -dates

# Verify certificate chain
openssl verify -CAfile nginx/ssl/example.com/chain.pem nginx/ssl/example.com/fullchain.pem
```

### Configuration Errors

```bash
# Test NGINX configuration
docker exec nginx-secure-proxy nginx -t

# Check NGINX error logs
docker logs nginx-secure-proxy
```

### Permission Issues

```bash
# Ensure correct ownership (host)
sudo chown -R 101:101 nginx/ssl

# Check permissions inside container
docker exec nginx-secure-proxy ls -la /etc/nginx/ssl
```

## Performance Tuning

### Worker Processes

Automatically configured to match CPU cores. Override in `nginx.conf`:

```nginx
worker_processes 4;
worker_rlimit_nofile 65535;
```

### Connection Limits

Adjust in `nginx.conf`:

```nginx
events {
    worker_connections 4096;
}
```

### Buffer Sizes

Tune based on your application in `nginx.conf`:

```nginx
client_body_buffer_size 128k;
client_max_body_size 10m;
```

## Contributing

Contributions are welcome! Please ensure:

- Follow existing security practices
- Test configurations thoroughly
- Update documentation
- Add comments for complex configurations

## License

MIT License - See LICENSE file for details

## Security Reporting

If you discover a security vulnerability, please email: security@example.com

## Support

- Documentation: See this README and inline comments
- Issues: GitHub Issues
- Examples: Check `nginx/conf.d/example-*.conf.disabled`

## Changelog

### Version 1.0.0

- Initial security-hardened release
- Alpine Linux base
- TLSv1.2/1.3 support
- Modern security headers
- Rate limiting
- Multiple proxy examples
- Comprehensive documentation

---

**Note**: This is a security-focused NGINX configuration. Always review and customize based on your specific requirements and security policies.
