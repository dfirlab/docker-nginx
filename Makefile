.PHONY: help build up down restart logs test validate clean ssl-gen

# Default target
help:
	@echo "Security-Hardened NGINX Docker Container - Available Commands:"
	@echo ""
	@echo "  make build         - Build the Docker image"
	@echo "  make up            - Start the containers"
	@echo "  make down          - Stop and remove containers"
	@echo "  make restart       - Restart the containers"
	@echo "  make logs          - View container logs"
	@echo "  make test          - Test NGINX configuration"
	@echo "  make validate      - Validate NGINX configuration"
	@echo "  make reload        - Reload NGINX configuration"
	@echo "  make shell         - Open shell in NGINX container"
	@echo "  make ssl-gen       - Generate self-signed SSL certificate"
	@echo "  make clean         - Remove containers, images, and volumes"
	@echo "  make security-scan - Scan Docker image for vulnerabilities"
	@echo ""

# Build the Docker image
build:
	@echo "Building Docker image..."
	docker-compose build

# Start containers
up:
	@echo "Starting containers..."
	docker-compose up -d

# Stop and remove containers
down:
	@echo "Stopping containers..."
	docker-compose down

# Restart containers
restart:
	@echo "Restarting containers..."
	docker-compose restart

# View logs
logs:
	@echo "Viewing logs (Ctrl+C to exit)..."
	docker-compose logs -f

# Test and validate NGINX configuration
test: validate

validate:
	@echo "Validating NGINX configuration..."
	docker exec nginx-secure-proxy nginx -t || \
		echo "Container not running. Build and start first with 'make build && make up'"

# Reload NGINX configuration
reload:
	@echo "Reloading NGINX configuration..."
	docker exec nginx-secure-proxy nginx -s reload

# Open shell in container
shell:
	@echo "Opening shell in NGINX container..."
	docker exec -it nginx-secure-proxy /bin/sh

# Generate self-signed SSL certificate
ssl-gen:
	@read -p "Enter domain name (default: localhost): " domain; \
	domain=$${domain:-localhost}; \
	echo "Generating self-signed certificate for $$domain..."; \
	./scripts/generate-self-signed-cert.sh $$domain

# Clean up everything
clean:
	@echo "Cleaning up containers, images, and volumes..."
	@read -p "This will remove all containers, images, and volumes. Continue? [y/N] " confirm; \
	if [ "$$confirm" = "y" ] || [ "$$confirm" = "Y" ]; then \
		docker-compose down -v; \
		docker rmi nginx-secure-proxy:latest 2>/dev/null || true; \
		echo "Cleanup complete."; \
	else \
		echo "Cleanup cancelled."; \
	fi

# Security scan using Trivy (if installed)
security-scan:
	@if command -v trivy >/dev/null 2>&1; then \
		echo "Scanning Docker image for vulnerabilities..."; \
		trivy image nginx-secure-proxy:latest; \
	else \
		echo "Trivy is not installed. Install it from: https://github.com/aquasecurity/trivy"; \
		echo "Or use Docker Scout:"; \
		echo "  docker scout cves nginx-secure-proxy:latest"; \
	fi

# Quick start - build, up, and show logs
quick-start: build up
	@echo "Waiting for container to start..."
	@sleep 3
	@echo ""
	@echo "Container is running! Access it at:"
	@echo "  HTTP:  http://localhost"
	@echo "  HTTPS: https://localhost (if SSL configured)"
	@echo ""
	@echo "View logs with: make logs"
	@echo "Test config with: make test"

# Status check
status:
	@echo "Container status:"
	@docker-compose ps
	@echo ""
	@echo "Recent logs:"
	@docker-compose logs --tail=20
