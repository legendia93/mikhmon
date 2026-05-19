FROM php:8.2-apache

# Enable mod_rewrite for URL routing
RUN a2enmod rewrite

# Install dependencies if needed
RUN apt-get update && apt-get install -y --no-install-recommends \
    && rm -rf /var/lib/apt/lists/*

# Copy mikhmon source code dan config folder (v4 membutuhkan keduanya)
COPY ./mikhmon/ /var/www/html/
COPY ./config/ /var/www/html/config/

# Set proper permissions for PHP to write data (database folder, config, etc)
RUN chown -R www-data:www-data /var/www/html \
    && chmod -R 755 /var/www/html \
    && find /var/www/html -type d -exec chmod 755 {} \; \
    && find /var/www/html -type f -exec chmod 644 {} \;

# Ensure database folder exists and is writable
RUN mkdir -p /var/www/html/database \
    && chown -R www-data:www-data /var/www/html/database \
    && chmod -R 775 /var/www/html/database

# Set PHP timezone
RUN echo "date.timezone=Asia/Jakarta" >> /usr/local/etc/php/conf.d/99-custom.ini \
    && echo "error_reporting=0" >> /usr/local/etc/php/conf.d/99-custom.ini

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
    CMD curl -f http://localhost/admin.php || exit 1
