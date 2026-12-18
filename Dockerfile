# Official DokuWiki image.
FROM dokuwiki/dokuwiki:stable

USER root

# Display installed PHP version for troubleshooting.
RUN php -v

# Minimum PHP version containing December 2026 security fixes.
ARG MIN_PHP_VERSION=8.4.29

# Validate PHP security patch level.
RUN php -r ' \
    $minimum = $argv[1]; \
    echo "Installed PHP: " . PHP_VERSION . "\n"; \
    echo "Required PHP: " . $minimum . "\n"; \
    if (version_compare(PHP_VERSION, $minimum, "<")) { \
        fwrite(STDERR, "ERROR: PHP security update required\n"); \
        exit(1); \
    } \
    echo "PHP security validation passed\n"; \
' "${MIN_PHP_VERSION}"

# SMTP plugin configuration.
ARG SMTP_PLUGIN_VERSION="2023-01-20"
ARG SMTP_PLUGIN_PATH="https://github.com/splitbrain/dokuwiki-plugin-smtp/zipball/master"

# Install dependencies and apply available OS security updates.
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        curl \
        unzip && \
    rm -rf /var/lib/apt/lists/*

# Apache port configuration.
# Official DokuWiki image already uses port 8080.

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

# Expose Apache port.
EXPOSE 8080

# Run as non-root user.
USER www-data