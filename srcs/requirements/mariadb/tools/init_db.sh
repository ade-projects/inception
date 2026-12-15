#!/bin/bash
set -e

# Read passwords from Docker secrets
DB_ROOT_PASS=$(cat /run/secrets/db_root_password)
DB_PASS=$(cat /run/secrets/db_password)

# Prepare runtime and data directories with proper ownership
mkdir -p /run/mysqld
chown -R mysql:mysql /run/mysqld /var/lib/mysql

# Initialize database and users only if needed
if [ ! -d "/var/lib/mysql/${MYSQL_DATABASE}" ]; then
	if [ ! -d "/var/lib/mysql/mysql" ]; then
		echo "Initializing MariaDB data directory..."
		mariadb-install-db --user=mysql --datadir=/var/lib/mysql > /dev/null
	fi
	echo "Configuring database and users..."
	mariadbd --user=mysql --bootstrap << SQL

USE mysql;
FLUSH PRIVILEGES;
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASS}';
CREATE DATABASE IF NOT EXISTS ${MYSQL_DATABASE};
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASS}';
GRANT ALL PRIVILEGES ON ${MYSQL_DATABASE}.* TO '${MYSQL_USER}'@'%';
FLUSH PRIVILEGES;
SQL
fi

# Replace shell with MariaDB as PID 1
echo "Starting MariaDB..."
exec mariadbd --user=mysql --console
