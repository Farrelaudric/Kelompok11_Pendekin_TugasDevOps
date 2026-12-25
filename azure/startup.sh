#!/bin/bash

CONFIG="/etc/nginx/sites-available/default"

if [ -f "$CONFIG" ]; then
    sed -i 's|root /home/site/wwwroot;|root /home/site/wwwroot/public;|g' "$CONFIG"
    if ! grep -qF 'try_files $uri $uri/ /index.php?$query_string;' "$CONFIG"; then
        sed -i '/^[[:space:]]*location \/ {/a \        try_files $uri $uri/ /index.php?$query_string;' "$CONFIG"
    fi
fi

mkdir -p /home/site/wwwroot/storage/framework/sessions \
         /home/site/wwwroot/storage/framework/views \
         /home/site/wwwroot/storage/framework/cache/data \
         /home/site/wwwroot/storage/logs \
         /home/site/wwwroot/bootstrap/cache
chown -R www-data:www-data /home/site/wwwroot/storage /home/site/wwwroot/bootstrap/cache 2>/dev/null || true
chmod -R 775 /home/site/wwwroot/storage /home/site/wwwroot/bootstrap/cache 2>/dev/null || true

if nginx -t; then
    service nginx reload || service nginx start
else
    echo "Nginx config test failed - cek /etc/nginx/sites-available/default di SSH console"
fi
