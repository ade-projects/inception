*This project has been created as part of the 42 curriculum by adeestev.*

# Inception

## Project Description

Inception is a system administration project focused on containerization and multi-service orchestration using Docker and Docker Compose. The objective is to deploy a secure, modular web infrastructure inside a Virtual Machine by building every service from scratch rather than pulling pre-built application images from DockerHub.

### Use of Docker

Docker is used to package each service (mariadb, wordpress and nginx) into its own lightweight, isolated container sharing the host Linux kernel. Docker Compose orchestrates the entire stack declaratively from a single file (docker-compose.yml), handling image builds, container startup order, internal DNS networking, persistent storage mounts, and credential injection via Docker secrets.

### Sources Included in the Project

* Makefile: Automates building, starting (make / make up), inspecting (make ps), stopping (make down), and fully cleaning (make fclean / make re) the infrastructure.
* srcs/docker-compose.yml: Defines the three services, custom inception bridge network, persistent volumes, healthchecks, and secrets.
* srcs/.env & secrets/: Separate non-sensitive configuration variables (domain, database name, usernames) from sensitive passwords stored in host secret files.
* srcs/requirements/mariadb/: Custom Dockerfile, MariaDB configuration (conf/), and tools/init_db.sh for automated database and user initialization.
* srcs/requirements/wordpress/: Custom Dockerfile, PHP-FPM pool configuration (conf/), and tools/setup_wp.sh for automated WordPress setup via WP-CLI.
* srcs/requirements/nginx/: Custom Dockerfile and NGINX configuration (conf/) enforcing HTTPS-only access with TLSv1.2/TLSv1.3 and FastCGI proxying.

### Main Design Choices

* Penultimate Stable Base OS (debian:bookworm): All three Dockerfiles pin Debian 12 (bookworm) explicitly (never :latest) for reproducibility and stability.
* Single Foreground Process (PID 1): Every container runs its main daemon directly in the foreground (exec mariadbd, exec php-fpm8.2 -F, and nginx -g "daemon off;") with no background hacks or infinite loops, ensuring proper signal handling and automatic restarts on failure.
* Initialization Scripts: init_db.sh (using mariadbd --bootstrap) and setup_wp.sh (using WP-CLI) check for existing data before initializing, so restarts and VM reboots preserve all WordPress content and database records.
* Strict Network & Port Isolation: Only nginx publishes port 443 to the host. wordpress (9000) and mariadb (3306) are reachable only inside the custom inception bridge network via Docker's internal DNS.
* Healthcheck-Driven Startup Order: WordPress waits for MariaDB to report healthy (depends_on with service_healthy) before attempting database connections.

---

## Project Architecture & Technical Comparisons

### Directory Structure

```text
.
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
├── secrets/
│   ├── db_password.txt
│   ├── db_root_password.txt
│   └── credentials.txt
└── srcs/
    ├── .env
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/
        │   ├── Dockerfile
        │   ├── conf/50-server.cnf
        │   └── tools/init_db.sh
        ├── nginx/
        │   ├── Dockerfile
        │   └── conf/nginx.conf
        └── wordpress/
            ├── Dockerfile
            ├── conf/www.conf
            └── tools/setup_wp.sh
```

### Virtual Machines vs. Docker

* Virtual Machines virtualize hardware through a hypervisor and boot a complete guest operating system (with its own kernel) for each instance. They provide strong kernel-level isolation but consume significant RAM, CPU, and disk space, with slow startup times.
* Docker Containers share the host machine's Linux kernel and isolate processes using Linux namespaces and cgroups. They package only the application and its dependencies, making them lightweight, fast to start, and easy to reproduce across environments.

### Secrets vs. Environment Variables

* Environment Variables (srcs/.env) are ideal for non-sensitive configuration values such as domain names (adeestev.42.fr), database names, and usernames. However, they are visible via docker inspect and inherited by child processes.
* Docker Secrets (secrets/ -> /run/secrets/) mount sensitive credentials (such as database and WordPress passwords) as read-only files in an in-memory temporary filesystem inside only the containers that require them, keeping passwords out of Dockerfiles, image layers, and docker inspect output.

### Docker Network vs. Host Network

* Host Network (network_mode: host) removes network isolation between the container and the host, exposing internal ports directly on the host machine and risking port conflicts.
* Custom Docker Bridge Network (inception) isolates container traffic from the host and provides built-in internal DNS resolution. Services communicate securely by service name (mariadb:3306, wordpress:9000) while only nginx publishes port 443 to the outside world.

### Docker Volumes vs. Bind Mounts

* Docker Volumes are managed directly by Docker under /var/lib/docker/volumes/, offering easy portability and Docker-managed permissions.
* Bind Mounts (or Local Driver Volumes with device:) map a specific host directory directly into a container. In Inception, named volumes configured with the local driver and o: bind map /home/adeestev/data/mariadb and /home/adeestev/data/wordpress so data persists reliably across container rebuilds and VM reboots at the exact path required by the subject.

---

## Instructions

### Prerequisites

* Linux Virtual Machine with **Docker**, **Docker Compose**, and **Make** installed.
* Domain adeestev.42.fr mapped to 127.0.0.1 in /etc/hosts.
* Configuration files populated in srcs/.env and secrets/.

### Usage

```bash
# Build images and start all services in the background
make

# Check running containers and their status
make ps

# Stop and remove containers and networks (preserves persistent data)
make down

# Full cleanup: removes containers, images, volumes, networks and host data
make fclean

# Full rebuild from scratch
make re
```

Access the website at https://adeestev.42.fr

---

## Resources

* [Docker Documentation](https://docs.docker.com/) — Dockerfile best practices, networking, and volumes.
* [Docker Compose Specification](https://docs.docker.com/compose/) — Multi-container orchestration, healthchecks, and secrets.
* [NGINX Documentation](https://nginx.org/en/docs/) — SSL/TLS configuration and FastCGI proxying.
* [MariaDB Knowledge Base](https://mariadb.com/kb/en/) — Server configuration and --bootstrap initialization.
* [WP-CLI Handbook](https://make.wordpress.org/cli/handbook/) — Automated WordPress installation and user management.

### AI Usage

AI assistance was used during this project for reviewing Docker/Compose configurations, debugging container networking and drafting documentation structure.
