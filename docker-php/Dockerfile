FROM php:8.4-apache

# Paquets système, extensions PHP et client MySQL
RUN apt-get update \
 && apt-get install -y --no-install-recommends git unzip libzip-dev libicu-dev mariadb-client \
 && docker-php-ext-install pdo_mysql mysqli zip intl \
 && rm -rf /var/lib/apt/lists/*

# Composer, copié depuis son image officielle
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
ENV COMPOSER_ALLOW_SUPERUSER=1

WORKDIR /var/www/html

# Dépendances PHP installées par Composer
COPY composer.json ./
RUN composer install --no-dev --no-interaction --prefer-dist --optimize-autoloader

# Code de l'application
COPY index.php db.php ./
ENV APP_VERSION=1.1
