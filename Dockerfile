# Official DokuWiki image.
# Must contain PHP 8.4.29 or later.
FROM dokuwiki/dokuwiki:stable

# Minimum PHP security patch version.
ARG MIN_PHP_VERSION=8.4.29

# Verify the base image contains the required PHP security fixes.
# Fail the build if the base image has not been updated.
RUN php -r ' \
    $minimum = getenv("MIN_PHP_VERSION"); \
    if (version_compare(PHP_VERSION, $minimum, "<")) { \
        fwrite(STDERR, "ERROR: PHP " . PHP_VERSION . \
            " is below required version " . $minimum . "\n"); \
        exit(1); \
    } \
    echo "PHP security version verified: " . PHP_VERSION . "\n"; \
'

# SMTP plugin configuration.
ARG SMTP_PLUGIN_VERSION="2023-01-20"
ARG SMTP_PLUGIN_PATH="https://github.com/splitbrain/dokuwiki-plugin-smtp/zipball/master"

USER root

# Install dependencies and apply available OS security updates.
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        curl \
        unzip && \
    rm -rf /var/lib/apt/lists/*

# Apache port configuration.
RUN echo "Listen 8080" > /etc/apache2/ports.conf && \
    sed -i 's/<VirtualHost *:80>/<VirtualHost *:8080>/' \
        /etc/apache2/sites-available/000-default.conf

# Healthcheck.
COPY root/var/www/html/health.php /var/www/html/health.php

# Install SMTP plugin.
WORKDIR /tmp/dokuwiki_plugin_install

RUN set -eux; \
    curl -fL -o smtp.zip "${SMTP_PLUGIN_PATH}"; \
    unzip smtp.zip; \
    mkdir -p /dokuwiki/lib/plugins/smtp; \
    cp -r ./splitbrain-dokuwiki-plugin-smtp*/* \
        /dokuwiki/lib/plugins/smtp/; \
    rm -rf /tmp/dokuwiki_plugin_install

# Permissions.
RUN chown www-data:www-data /var/www/html/health.php && \
    chmod 644 /var/www/html/health.php && \
    chown -R www-data:www-data /dokuwiki/lib/plugins/smtp

EXPOSE 8080

USER www-data