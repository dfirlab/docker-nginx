#!/bin/sh
# Security-hardened NGINX Docker entrypoint script

set -e

# Color output for better readability
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Print with color
log_info() {
    echo "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo "${RED}[ERROR]${NC} $1"
}

# Security check: Verify we're running as non-root user
check_user() {
    if [ "$(id -u)" = "0" ]; then
        log_error "Container is running as root! This is a security risk."
        log_error "Please run the container with user: '101:101' or as non-root user."
        exit 1
    fi
    log_info "Running as user: $(id -u):$(id -g) (non-root) ✓"
}

# Validate NGINX configuration
validate_config() {
    log_info "Validating NGINX configuration..."

    if nginx -t 2>&1; then
        log_info "NGINX configuration is valid ✓"
    else
        log_error "NGINX configuration validation failed!"
        log_error "Please check your configuration files."
        exit 1
    fi
}

# Check file permissions
check_permissions() {
    log_info "Checking file permissions..."

    # Check if critical directories are writable
    if [ ! -w "/var/log/nginx" ]; then
        log_error "/var/log/nginx is not writable"
        exit 1
    fi

    if [ ! -w "/var/cache/nginx" ]; then
        log_error "/var/cache/nginx is not writable"
        exit 1
    fi

    log_info "File permissions are correct ✓"
}

# Check SSL certificates if HTTPS is configured
check_ssl_certificates() {
    log_info "Checking SSL certificates..."

    # Check if any .conf file contains ssl_certificate directive
    if grep -r "ssl_certificate" /etc/nginx/conf.d/*.conf 2>/dev/null | grep -v "^#" | grep -qv ".disabled:"; then
        log_warn "SSL certificates configured. Please ensure certificates are valid."

        # Try to find certificate paths
        CERT_PATHS=$(grep -r "ssl_certificate " /etc/nginx/conf.d/*.conf 2>/dev/null | grep -v "^#" | grep -v ".disabled:" | awk '{print $2}' | tr -d ';' || true)

        if [ -n "$CERT_PATHS" ]; then
            for cert in $CERT_PATHS; do
                if [ ! -f "$cert" ]; then
                    log_warn "Certificate not found: $cert"
                    log_warn "Please mount your SSL certificates or disable HTTPS configuration."
                else
                    log_info "Found certificate: $cert ✓"
                fi
            done
        fi
    else
        log_info "No SSL configuration found (HTTP only mode)"
    fi
}

# Create necessary directories
create_directories() {
    log_info "Ensuring necessary directories exist..."

    # These directories should already exist from Dockerfile, but double-check
    mkdir -p /var/log/nginx /var/cache/nginx /var/run 2>/dev/null || true

    log_info "Directory structure ready ✓"
}

# Security: Check for common misconfigurations
check_security_config() {
    log_info "Checking security configurations..."

    # Check if server_tokens is off
    if grep -r "server_tokens" /etc/nginx/nginx.conf | grep -q "off"; then
        log_info "server_tokens is disabled ✓"
    else
        log_warn "server_tokens should be set to 'off' for security"
    fi

    # Check for security headers
    if grep -r "X-Frame-Options\|X-Content-Type-Options\|X-XSS-Protection" /etc/nginx/ >/dev/null 2>&1; then
        log_info "Security headers are configured ✓"
    else
        log_warn "Consider adding security headers to your configuration"
    fi

    log_info "Security check completed ✓"
}

# Display startup information
display_info() {
    echo ""
    echo "======================================"
    echo "  NGINX Security-Hardened Proxy"
    echo "======================================"
    echo "Version: NGINX $(nginx -v 2>&1 | awk -F'/' '{print $2}')"
    echo "User: $(id -un):$(id -gn)"
    echo "Platform: $(uname -s) $(uname -m)"
    echo "======================================"
    echo ""
}

# Main execution
main() {
    display_info

    # Run security and validation checks
    check_user
    create_directories
    check_permissions
    validate_config
    check_ssl_certificates
    check_security_config

    log_info "All checks passed! Starting NGINX..."
    echo ""

    # Execute the main command (passed as arguments to this script)
    exec "$@"
}

# Run main function
main "$@"
