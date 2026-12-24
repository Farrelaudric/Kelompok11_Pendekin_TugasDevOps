
# ==================================================
# STAGE 1: BASE PHP 8.4
# ==================================================
FROM php:8.4-cli AS base

# Install PHP Extension Installer
COPY --from=mlocati/php-extension-installer:latest \
    /usr/bin/install-php-extensions \
    /usr/local/bin/

# Install system dependencies and PHP extensions
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    unzip \
    curl \
    libzip-dev \
    default-mysql-client \
    && install-php-extensions \
        pdo_mysql \
        zip \
        mbstring \
        redis \
        bcmath \
        pcntl \
        opcache \
    && rm -rf /var/lib/apt/lists/*

# Install Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# Working directory
WORKDIR /var/www/html


# ==================================================
# STAGE 2: TESTING
# ==================================================
FROM base AS tester

# Copy Composer files
COPY composer.json composer.lock ./

# Install dependencies
RUN composer install \
    --no-interaction \
    --prefer-dist \
    --no-scripts

# Copy application source code
COPY . .

# Clear Laravel cached package files
RUN rm -f \
    bootstrap/cache/packages.php \
    bootstrap/cache/services.php

# Discover Laravel packages
RUN php artisan package:discover --ansi

# Generate temporary environment for testing
RUN cp -n .env.example .env || true

# Generate Laravel application key for testing
RUN php artisan key:generate --force

# Run automated tests
RUN php artisan test


# ==================================================
# STAGE 3: PRODUCTION RUNTIME
# ==================================================
FROM base AS runtime

# Copy Composer files
COPY composer.json composer.lock ./

# Install production dependencies only
RUN composer install \
    --no-dev \
    --no-interaction \
    --prefer-dist \
    --optimize-autoloader \
    --no-scripts

# Copy application source code
COPY . .

# Clear cached Laravel package files
RUN rm -f \
    bootstrap/cache/packages.php \
    bootstrap/cache/services.php

# Discover Laravel packages
RUN php artisan package:discover --ansi

# Create Laravel storage directories
RUN mkdir -p \
    storage/framework/sessions \
    storage/framework/views \
    storage/framework/cache/data \
    storage/logs \
    bootstrap/cache

# Set permissions
RUN chown -R www-data:www-data storage bootstrap/cache \
    && chmod -R 775 storage bootstrap/cache

# Expose Laravel port
EXPOSE 8000

# ==================================================
# APPLICATION STARTUP
# ==================================================
CMD ["sh", "-c", "php artisan config:clear && until php -r 'try { new PDO(\"mysql:host=\" . getenv(\"DB_HOST\") . \";port=\" . getenv(\"DB_PORT\") . \";dbname=\" . getenv(\"DB_DATABASE\"), getenv(\"DB_USERNAME\"), getenv(\"DB_PASSWORD\")); exit(0); } catch (Throwable $e) { exit(1); }'; do echo 'Waiting for MySQL...'; sleep 3; done && php artisan migrate --force && php artisan serve --host=0.0.0.0 --port=8000"]
