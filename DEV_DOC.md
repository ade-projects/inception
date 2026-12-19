# Developer Documentation

This guide covers setting up the development environment from scratch, building and managing the infrastructure, and understanding how data persistence is implemented.

---

## 1. Environment Setup from Scratch

### Prerequisites

* A Linux VM (Debian/Ubuntu) with Docker Engine, Docker Compose, Make and OpenSSL installed.
* Your user added to the docker group (or sudo privileges for Docker commands and host volume cleanup).

### Host Domain Resolution

Map the project domain to localhost in /etc/hosts:

```bash
echo "127.0.0.1 adeestev.42.fr" | sudo tee -a /etc/hosts
```

### Configuration Files & Secrets

Before building, ensure the following untracked files are created:

1. srcs/.env: Define the non-sensitive infrastructure variables (such as DOMAIN_NAME, MYSQL_DATABASE, MYSQL_USER, and WP_TITLE).
2. secrets/ directory: Create the three secret files mounted by srcs/docker-compose.yml:
   * db_password.txt: Plain-text password for the MariaDB WordPress user (single line, no trailing unintended whitespace).
   * db_root_password.txt: Plain-text password for the MariaDB root user.
   * credentials.txt: Key-value file defining the WordPress administrator and regular user accounts:

     ```env
     WP_ADMIN_USER='<admin_username>'   # Must not contain 'admin' or 'Admin'
     WP_ADMIN_PASS='<admin_password>'
     WP_ADMIN_EMAIL='<admin_email>'
     WP_USER='<regular_username>'
     WP_USER_PASS='<regular_password>'
     WP_USER_EMAIL='<regular_email>'
     ```
3. Host data directories: The Makefile automatically ensures /home/adeestev/data/mariadb and /home/adeestev/data/wordpress exist before starting the stack.

---

## 2. Building and Launching the Project

The Makefile wraps docker compose -f srcs/docker-compose.yml for consistent lifecycle management:

```bash
# Build all three custom Debian 12 (bookworm) images and start containers
make

# Stop and remove containers and networks (keeps volumes and host data)
make down

# Completely wipe containers, images, volumes, networks, and /home/adeestev/data/*
make fclean

# Clean everything and rebuild from scratch
make re
```

### Startup Order & Initialization

1. mariadb starts first. init_db.sh checks whether the database is already initialized; on first boot, it configures users and databases via mariadbd --user=mysql --bootstrap, then hands off PID 1 to exec mariadbd --user=mysql --console.
2. wordpress waits for MariaDB (depends_on with service_healthy). setup_wp.sh downloads WordPress and runs wp core install + wp user create if wp-config.php does not yet exist, then hands off PID 1 to exec php-fpm8.2 -F.
3. nginx starts after WordPress, running nginx -g "daemon off;" as PID 1, serving static files from the shared WordPress volume and forwarding .php requests to wordpress:9000.

---

## 3. Useful Management & Debugging Commands

### Containers & Logs

```bash
# List container status and published ports
docker compose -f srcs/docker-compose.yml ps

# Follow real-time logs for a specific service (mariadb, wordpress, or nginx)
docker compose -f srcs/docker-compose.yml logs -f wordpress

# Open an interactive shell inside a running container
docker exec -it nginx bash
docker exec -it wordpress bash
docker exec -it mariadb bash
```

### Database & WordPress CLI

```bash
# Connect to MariaDB interactively
docker exec -it mariadb mariadb -u <MYSQL_USER> -p

# List WordPress users via WP-CLI
docker exec wordpress wp user list --allow-root --path=/var/www/html
```

### Images, Networks & Volumes

```bash
# Verify custom local images
docker images

# Inspect the custom bridge network and container IP assignments
docker network ls
docker network inspect inception_network

# Inspect persistent volumes and verify host bind paths
docker volume ls
docker volume inspect mariadb_data_in_host
docker volume inspect wordpress_data_in_host
```

---

## 4. Data Storage & Persistence

All persistent state is stored on the host VM under /home/adeestev/data/, mounted into the containers via named Docker volumes configured with the local driver and o: bind:

| Volume Name | Host Path | Container Mount Point(s) | Purpose |
| --- | --- | --- | --- |
| mariadb_data | /home/adeestev/data/mariadb | /var/lib/mysql (mariadb) | Stores MariaDB tables, InnoDB files, and user grants. |
| wordpress_data | /home/adeestev/data/wordpress | /var/www/html (wordpress, nginx) | Stores WordPress core files, wp-config.php, themes, and uploads; shared so NGINX can serve static assets directly. |

### How Persistence Works Across Restarts & Reboots

* Stopping containers (make down), rebuilding images (make down && make up), or rebooting the VM leaves /home/adeestev/data/ untouched.
* When init_db.sh and setup_wp.sh detect existing data in /var/lib/mysql or /var/www/html/wp-config.php, they skip first-time setup and launch their daemons directly against the preserved data.
* Only make fclean removes /home/adeestev/data/* to allow a clean first-boot test.