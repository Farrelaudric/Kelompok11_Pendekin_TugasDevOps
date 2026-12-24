# ==========================================
# STAGE 1: BASE PHP
# ==========================================
FROM php:8.4-cli AS base

COPY --from=mlocati/php-extension-installer:latest /usr/bin/install-php-extensions /usr/local/bin/

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    unzip \
    libzip-dev \
    default-mysql-client \
    sqlite3 \
    libsqlite3-dev \
    && rm -rf /var/lib/apt/lists/* \
    && install-php-extensions pdo_mysql pdo_sqlite zip mbstring redis bcmath pcntl opcache

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html


# ==========================================
# STAGE 2: TESTER
# ==========================================
FROM base AS tester

COPY composer.json composer.lock ./

RUN composer install \
    --no-interaction \
    --prefer-dist \
    --no-scripts

COPY . .

RUN rm -f bootstrap/cache/packages.php bootstrap/cache/services.php \
    && php artisan package:discover --ansi

# Membuat konfigurasi khusus untuk testing (tanpa menjalankan test saat build)
RUN cp -n .env.example .env || true \
    && mkdir -p database \
    && touch database/testing.sqlite

# Default env untuk pengujian saat docker run
ENV APP_ENV=testing
ENV DB_CONNECTION=sqlite
ENV DB_DATABASE=/var/www/html/database/testing.sqlite
ENV CACHE_STORE=array
ENV SESSION_DRIVER=array
ENV QUEUE_CONNECTION=sync
ENV MAIL_MAILER=array

RUN php artisan key:generate --force

CMD ["php", "artisan", "test"]


# ==========================================
# STAGE 3: PRODUCTION RUNTIME
# ==========================================
FROM base AS runtime

COPY composer.json composer.lock ./

RUN composer install \
    --no-dev \
    --no-interaction \
    --prefer-dist \
    --optimize-autoloader \
    --no-scripts

COPY . .

RUN rm -f bootstrap/cache/packages.php bootstrap/cache/services.php \
    && php artisan package:discover --ansi

RUN mkdir -p \
    storage/framework/sessions \
    storage/framework/views \
    storage/framework/cache/data \
    storage/logs \
    bootstrap/cache \
    && chown -R www-data:www-data storage bootstrap/cache \
    && chmod -R 775 storage bootstrap/cache

EXPOSE 8000

CMD ["sh", "-c", "php artisan config:clear && until php -r 'try { new PDO(\"mysql:host=\" . getenv(\"DB_HOST\") . \";port=\" . getenv(\"DB_PORT\") . \";dbname=\" . getenv(\"DB_DATABASE\"), getenv(\"DB_USERNAME\"), getenv(\"DB_PASSWORD\")); exit(0); } catch (Exception $e) { exit(1); }'; do sleep 2; done && php artisan migrate --force && php artisan serve --host=0.0.0.0 --port=8000"]
