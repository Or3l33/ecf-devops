FROM php:7.4-apache
RUN docker-php-ext-install mysqli
ARG TL_VERSION=1.9.20
RUN curl -fsSL https://github.com/TestLinkOpenSourceTRMS/testlink-code/archive/refs/tags/${TL_VERSION}.tar.gz \
      | tar -xz --strip-components=1 -C /var/www/html \
 && mkdir -p /var/testlink/logs /var/testlink/upload_area \
 && chown -R www-data:www-data /var/www/html /var/testlink
RUN printf "max_execution_time=120\nsession.gc_maxlifetime=2400\n" > /usr/local/etc/php/conf.d/testlink.ini
