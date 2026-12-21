#!/bin/bash
set -e

# redis.conf can't read a file, so build the final config at start
# with the password taken from the Docker secret.
cp /etc/redis/redis.conf /run/redis.conf
echo "requirepass $(cat /run/secrets/redis_password)" >> /run/redis.conf
chmod 600 /run/redis.conf

exec redis-server /run/redis.conf
