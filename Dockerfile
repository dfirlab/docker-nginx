# Multi-stage build for security-hardened NGINX
FROM alpine:3.20 AS builder

# Install build dependencies
RUN apk add --no-cache \
    nginx \
    nginx-mod-http-headers-more \
    nginx-mod-http-geoip2

# Final stage - minimal runtime image
FROM alpine:3.20

LABEL maintainer="dfirlab" \
      description="Security-hardened NGINX for TLS proxy and self-hosted applications" \
      version="1.0.0"

# Install runtime dependencies only
RUN apk add --no-cache \
    nginx \
    nginx-mod-http-headers-more \
    nginx-mod-http-geoip2 \
    openssl \
    ca-certificates \
    tzdata \
    && rm -rf /var/cache/apk/*

# Create nginx user and group with specific UID/GID for consistency
RUN addgroup -g 101 -S nginx \
    && adduser -S -D -H -u 101 -h /var/cache/nginx -s /sbin/nologin -G nginx -g nginx nginx

# Create necessary directories with proper permissions
RUN mkdir -p /var/log/nginx /var/cache/nginx /etc/nginx/conf.d \
    /etc/nginx/ssl /etc/nginx/includes /var/www/html \
    && chown -R nginx:nginx /var/log/nginx /var/cache/nginx /var/www/html \
    && chmod -R 755 /var/log/nginx /var/cache/nginx \
    && chmod 700 /etc/nginx/ssl

# Copy NGINX configuration files
COPY --chown=root:root nginx/nginx.conf /etc/nginx/nginx.conf
COPY --chown=root:root nginx/conf.d/ /etc/nginx/conf.d/
COPY --chown=root:root nginx/includes/ /etc/nginx/includes/

# Copy entrypoint script
COPY --chown=root:root docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh

# Create default index page
RUN echo '<!DOCTYPE html><html><head><title>NGINX Secure Proxy</title></head><body><h1>NGINX is running</h1><p>This is a security-hardened NGINX reverse proxy.</p></body></html>' > /var/www/html/index.html \
    && chown nginx:nginx /var/www/html/index.html

# Security: Set proper permissions for nginx.conf (read-only)
RUN chmod 644 /etc/nginx/nginx.conf \
    && chmod 644 /etc/nginx/conf.d/*.conf 2>/dev/null || true \
    && chmod 644 /etc/nginx/includes/*.conf 2>/dev/null || true

# Expose ports
EXPOSE 80 443

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget --quiet --tries=1 --spider http://localhost:80/health || exit 1

# Switch to non-root user
USER nginx

# Stop signal
STOPSIGNAL SIGQUIT

# Entrypoint
ENTRYPOINT ["/docker-entrypoint.sh"]

# Default command
CMD ["nginx", "-g", "daemon off;"]
