FROM debian:bookworm

# Download WordPress at build time, in an early layer: it stays cached even
# when the package list below changes, and the first start needs no network.
RUN apt-get update && apt-get install -y --no-install-recommends wget ca-certificates \
 && rm -rf /var/lib/apt/lists/* \
 && mkdir -p /usr/src/wordpress \
 && wget -q https://wordpress.org/latest.tar.gz -O /tmp/wordpress.tar.gz \
 && tar -xzf /tmp/wordpress.tar.gz -C /usr/src/wordpress --strip-components=1 \
 && rm /tmp/wordpress.tar.gz

RUN apt-get update && apt-get install -y --no-install-recommends \
    php-fpm \
    php-opcache \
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

RUN rm /etc/php/8.2/fpm/pool.d/www.conf

COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh

RUN chmod +x /usr/local/bin/docker-entrypoint.sh

WORKDIR /var/www/html

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]