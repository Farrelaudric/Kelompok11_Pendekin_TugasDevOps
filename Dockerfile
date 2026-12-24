# ==========================================
# STAGE 1: BASE PHP
# ==========================================
FROM php:8.4-cli AS base

COPY --from=mlocati/php-extension-installer:latest /usr/bin/install-php-extensions /usr/local/bin/

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    unzip \
    libzip-dev \
    libsqlite3-dev \
    && rm -rf /var/lib/apt/lists/* \
    && install-php-extensions pdo_mysql pdo_sqlite zip mbstring redis bcmath pcntl opcache

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html


# ==========================================
# STAGE 2: TESTER
# ==========================================
FROM base AS tester

ENV COMPOSER_ALLOW_SUPERUSER=1 \
    APP_ENV=testing \
    DB_CONNECTION=sqlite \
    DB_DATABASE=/var/www/html/database/testing.sqlite \
    CACHE_STORE=array \
    SESSION_DRIVER=array \
    QUEUE_CONNECTION=sync \
    MAIL_MAILER=array

COPY composer.json composer.lock ./

RUN composer install \
    --no-interaction \
    --prefer-dist \
    --no-scripts

COPY . .

RUN mkdir -p database storage/framework/{sessions,views,cache/data} storage/logs bootstrap/cache \
    && touch database/testing.sqlite \
    && cp -n .env.example .env || true \
    && rm -f bootstrap/cache/packages.php bootstrap/cache/services.php \
    && composer dump-autoload --optimize \
    && php artisan package:discover --ansi \
    && php artisan key:generate --force

CMD ["php", "artisan", "test"]


# ==========================================
# STAGE 3: PRODUCTION RUNTIME
# ==========================================
FROM php:8.4-cli AS runtime

COPY --from=mlocati/php-extension-installer:latest /usr/bin/install-php-extensions /usr/local/bin/

RUN apt-get update && apt-get install -y --no-install-recommends \
    unzip \
    libzip-dev \
    && rm -rf /var/lib/apt/lists/* \
    && install-php-extensions pdo_mysql zip mbstring redis bcmath pcntl opcache

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

ENV COMPOSER_ALLOW_SUPERUSER=1 \
    APP_ENV=production

COPY composer.json composer.lock ./

RUN composer install \
    --no-dev \
    --no-interaction \
    --prefer-dist \
    --optimize-autoloader \
    --no-scripts

COPY . .

RUN printf '%s\n' \
    '#!/usr/bin/env sh' \
    'set -e' \
    'php artisan package:discover --ansi || true' \
    'if [ -n "${DB_HOST:-}" ]; then' \
    '  echo "Waiting for database at ${DB_HOST}:${DB_PORT:-3306}..."' \
    '  TRIES=0' \
    '  MAX_TRIES=30' \
    '  until php -r '\''$host = getenv("DB_HOST"); $port = getenv("DB_PORT") ?: "3306"; $db = getenv("DB_DATABASE"); $user = getenv("DB_USERNAME"); $pass = getenv("DB_PASSWORD"); $dsn = "mysql:host={$host};port={$port};dbname={$db}"; new PDO($dsn, $user, $pass, [PDO::ATTR_TIMEOUT => 3]);'\'' >/dev/null 2>&1; do' \
    '    TRIES=$((TRIES + 1))' \
    '    if [ "$TRIES" -ge "$MAX_TRIES" ]; then' \
    '      echo "Database connection timeout after ${MAX_TRIES} attempts."' \
    '      exit 1' \
    '    fi' \
    '    sleep 2' \
    '  done' \
    'fi' \
    'if [ "${RUN_MIGRATIONS:-false}" = "true" ]; then' \
    '  php artisan migrate --force' \
    'fi' \
    'php artisan config:cache || true' \
    'php artisan route:cache || true' \
    'php artisan view:cache || true' \
    'exec php artisan serve --host=0.0.0.0 --port=8000' \
    > /usr/local/bin/docker-entrypoint.sh

RUN mkdir -p \
    storage/framework/sessions \
    storage/framework/views \
    storage/framework/cache/data \
    storage/logs \
    bootstrap/cache \
    && rm -f bootstrap/cache/packages.php bootstrap/cache/services.php \
    && chown -R www-data:www-data /var/www/html /usr/local/bin/docker-entrypoint.sh \
    && chmod +x /usr/local/bin/docker-entrypoint.sh \
    && chmod -R 775 storage bootstrap/cache

USER www-data

EXPOSE 8000

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
