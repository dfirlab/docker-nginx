#!/bin/bash
# Generate self-signed SSL certificates for development/testing
# WARNING: DO NOT use self-signed certificates in production!
# Use Let's Encrypt or a trusted CA for production certificates.

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default values
DOMAIN="${1:-localhost}"
DAYS="${2:-365}"
SSL_DIR="./nginx/ssl/${DOMAIN}"

# Print functions
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Banner
echo ""
echo "=========================================="
echo "  Self-Signed SSL Certificate Generator"
echo "=========================================="
echo ""

# Warning about self-signed certificates
print_warning "Self-signed certificates are for DEVELOPMENT/TESTING only!"
print_warning "DO NOT use in production. Use Let's Encrypt or a trusted CA."
echo ""

# Display configuration
print_info "Configuration:"
echo "  Domain: ${DOMAIN}"
echo "  Validity: ${DAYS} days"
echo "  Output directory: ${SSL_DIR}"
echo ""

# Check if openssl is installed
if ! command -v openssl &> /dev/null; then
    print_error "OpenSSL is not installed. Please install it first."
    exit 1
fi

# Create SSL directory
print_info "Creating SSL directory..."
mkdir -p "${SSL_DIR}"

# Generate private key
print_info "Generating private key..."
openssl genrsa -out "${SSL_DIR}/privkey.pem" 4096

# Generate certificate signing request (CSR) and certificate
print_info "Generating self-signed certificate..."
openssl req -new -x509 \
    -key "${SSL_DIR}/privkey.pem" \
    -out "${SSL_DIR}/fullchain.pem" \
    -days "${DAYS}" \
    -subj "/C=US/ST=State/L=City/O=Organization/OU=Development/CN=${DOMAIN}" \
    -addext "subjectAltName=DNS:${DOMAIN},DNS:*.${DOMAIN},DNS:localhost,IP:127.0.0.1"

# Create chain.pem (same as fullchain for self-signed)
print_info "Creating certificate chain..."
cp "${SSL_DIR}/fullchain.pem" "${SSL_DIR}/chain.pem"

# Generate DH parameters (optional, for stronger security)
print_info "Generating Diffie-Hellman parameters (this may take a while)..."
openssl dhparam -out "${SSL_DIR}/dhparam.pem" 2048

# Set proper permissions
print_info "Setting file permissions..."
chmod 600 "${SSL_DIR}/privkey.pem"
chmod 644 "${SSL_DIR}/fullchain.pem"
chmod 644 "${SSL_DIR}/chain.pem"
chmod 644 "${SSL_DIR}/dhparam.pem"

# Display certificate information
echo ""
print_success "Certificate generated successfully!"
echo ""
print_info "Certificate details:"
openssl x509 -in "${SSL_DIR}/fullchain.pem" -noout -subject -dates -issuer

# Display file locations
echo ""
print_info "Generated files:"
echo "  Private Key: ${SSL_DIR}/privkey.pem"
echo "  Certificate: ${SSL_DIR}/fullchain.pem"
echo "  Chain: ${SSL_DIR}/chain.pem"
echo "  DH Params: ${SSL_DIR}/dhparam.pem"

# Usage instructions
echo ""
print_info "Usage in NGINX configuration:"
echo "  ssl_certificate ${SSL_DIR}/fullchain.pem;"
echo "  ssl_certificate_key ${SSL_DIR}/privkey.pem;"
echo "  ssl_trusted_certificate ${SSL_DIR}/chain.pem;"
echo "  ssl_dhparam ${SSL_DIR}/dhparam.pem;"

# Trust instructions
echo ""
print_warning "To trust this certificate locally:"
echo "  macOS: sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain ${SSL_DIR}/fullchain.pem"
echo "  Linux: sudo cp ${SSL_DIR}/fullchain.pem /usr/local/share/ca-certificates/${DOMAIN}.crt && sudo update-ca-certificates"
echo "  Windows: Import ${SSL_DIR}/fullchain.pem into 'Trusted Root Certification Authorities'"

echo ""
print_success "Done!"
echo ""
