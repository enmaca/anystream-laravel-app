# Dockerfile
FROM  dunglas/frankenphp:1.10.1-php8.4-trixie AS app


# Herramientas del sistema útiles para composer/zip
RUN apt-get update \
 && apt-get install -y --no-install-recommends unzip p7zip-full git \
 && rm -rf /var/lib/apt/lists/*

RUN echo "Building with rdkafka..." && \
    apt-get update && \
    apt-get install -y --no-install-recommends \
      librdkafka-dev \
      build-essential \
      pkg-config \
      libssl-dev \
      nodejs \
      npm \
      curl \
      ca-certificates \
      vim \
      redis-tools \
      zlib1g-dev && \
    pecl install rdkafka-6.0.5 && \
    docker-php-ext-enable rdkafka && \
    # limpiar toolchain que ya no se necesita + cachés
    apt-get purge -y --auto-remove build-essential php-dev php-pear pkg-config && \
    rm -rf /var/lib/apt/lists/*

RUN pecl install swoole && docker-php-ext-enable swoole

# Extensiones PHP necesarias para Laravel/Composer/Octane
RUN install-php-extensions \
    pdo_mysql \
    zip \
    pcntl \
    bcmath \
    intl \
    opcache \
    redis \
    opentelemetry

# Dependencias del sistema útiles (si las necesitas)
# RUN apt-get update && apt-get install -y git unzip && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
COPY . /app

RUN rm -rf /app/vendor /app/node_modules /app/*.env /app/.env /app/docker-compose /app/public/build

COPY Caddyfile /etc/frankenphp/Caddyfile

RUN rm -f Caddyfile

RUN mkdir -p /config/composer && chmod 777 /config/composer
ENV COMPOSER_HOME=/config/composer

RUN --mount=type=secret,id=github_token \
    GITHUB_TOKEN="$(cat /run/secrets/github_token 2>/dev/null || true)" && \
    if [ -n "${GITHUB_TOKEN}" ]; then \
      composer config --global --auth github-oauth.github.com "${GITHUB_TOKEN}"; \
    else \
      echo "GITHUB_TOKEN not provided; skipping Composer GitHub auth configuration"; \
    fi

RUN composer install --no-dev --optimize-autoloader \
 && npm install --prefix vendor/uxmaltech/backoffice-ui \
 && npm install

RUN rm -rf /config/composer

# Exponer no es necesario para frankenphp en Compose, pero no estorba
EXPOSE 80

# La imagen de frankenphp ya inicia Caddy/FrankenPHP leyendo /etc/frankenphp/Caddyfile
