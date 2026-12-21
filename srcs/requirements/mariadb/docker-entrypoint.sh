#!/bin/bash
set -e

# Passwords come from Docker secrets, not from environment variables
MARIADB_PASSWORD="$(cat /run/secrets/db_password)"
MARIADB_ROOT_PASSWORD="$(cat /run/secrets/db_root_password)"

echo "mariadbd is starting ..."
mkdir -p /run/mysqld
chown mysql:mysql /run/mysqld

if [ ! -d "/var/lib/mysql/mysql" ]; then
    echo "First Setup ... No database found. Initializing..."
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql
fi

mariadbd --user=mysql --console --skip-networking --datadir=/var/lib/mysql &
TMP_PID=$!

echo "Waiting for mariadbd to start ..."
until mariadb-admin ping --silent >/dev/null 2>&1; do
    sleep 1
done
echo "mariadbd is ready ..."

cat > /tmp/init.sql <<EOF
CREATE DATABASE IF NOT EXISTS \`${MARIADB_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MARIADB_USER}'@'%' IDENTIFIED BY '${MARIADB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MARIADB_DATABASE}\`.* TO '${MARIADB_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${MARIADB_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
EOF

mariadb --user=root -p"${MARIADB_ROOT_PASSWORD}" < /tmp/init.sql
rm -f /tmp/init.sql   # don't leave passwords lying around in the container

echo "Shutting down temporary server..."
mariadb-admin -u root -p"${MARIADB_ROOT_PASSWORD}" shutdown
wait "$TMP_PID"

exec mariadbd --user=mysql --console --bind-address=0.0.0.0 --datadir=/var/lib/mysql