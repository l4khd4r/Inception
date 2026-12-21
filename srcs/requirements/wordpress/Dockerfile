FROM debian:bookworm

RUN apt-get update && apt-get install -y \
    php-fpm \
    php-mysql \
    php-curl \
    php-gd \
    php-mbstring \
    php-xml \
    php-redis \
    php-zip \
    mariadb-client \
    wget \
    redis-tools \
    curl \
    tar \
    unzip \
 && rm -rf /var/lib/apt/lists/*

RUN wget https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    -O /usr/local/bin/wp \
 && chmod +x /usr/local/bin/wp

# Download WordPress at build time (cached in the image layer) instead of at
# every first start: faster, works offline and keeps the healthcheck short.
RUN mkdir -p /usr/src/wordpress \
 && wget -q https://wordpress.org/latest.tar.gz -O /tmp/wordpress.tar.gz \
 && tar -xzf /tmp/wordpress.tar.gz -C /usr/src/wordpress --strip-components=1 \
 && rm /tmp/wordpress.tar.gz

RUN rm /etc/php/8.2/fpm/pool.d/www.conf

COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

RUN chmod +x /usr/local/bin/docker-entrypoint.sh

WORKDIR /var/www/html

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]