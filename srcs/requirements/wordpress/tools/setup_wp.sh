#!/bin/bash
set -e

# Read passwords and credentials from Docker secrets
DB_PASS=$(cat /run/secrets/db_password)
source /run/secret/credentials

# Wait for MariaDB ready to accept connections
echo "Waiting for MariaDB..."
until mariadb-admin ping -h"mariadb" -u"${MYSQL_USER}" -p"${DB_PASS}" --silent; do
	sleep 2
done
echo "MariaDB is ready!"

# Install and configure Wordpress only if no wp-config.php exists yet
if [ ! -f "/var/www/html/wp-config.php" ]; then
	echo "Downloading Worpress..."
	wp core download --allow-root

	echo "Creating wp-config.php..."
	wp config create \
		--dbname="${MYSQL_DATABASE}" \
		--dbuser="${MYSQL_USER}" \
		--dbpass="${DB_PASS}" \
		--dbhost="mariadb:3306" \
		--allow-root

	echo "Installing and creating admin..."
	wp core install \
		--url="https://${DOMAIN_NAME}" \
		--title="${WP_TITLE}" \
		--admin_user="${WP_ADMIN_USER}" \
		--admin_password="${WP_ADMIN_PASS}" \
		--admin_email="${WP_ADMIN_EMAIL}" \
		--skip-email \
		--allow-root

	echo "Creating user..."
	wp user create "${WP_USER}" "${WP_USER_EMAIL}" \
		--role=author \
		--user_pass="${WP_USER_PASS}" \
		--allow-root
fi

# Check www-data owns website files and runtime dir exists
chown -R www-data:www-data /var/www.html
mkdir -p /run/php

# Replace shell with PHP-FPM in foreground as PID 1
echo "Starting PHP-FPM..."
exec php-fpm8.2 -F
