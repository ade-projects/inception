# User Documentation

This guide explains how to start, use, and verify the Inception web stack as an end user or administrator.

---

## 1. Services Provided

The stack runs three coordinated services:

* NGINX (HTTPS Reverse Proxy): Serves the website securely on port 443 using TLSv1.2/TLSv1.3. Plain HTTP (port 80) is intentionally disabled.
* WordPress (CMS + PHP-FPM): Hosts the live website and administration dashboard.
* MariaDB (Database): Stores all WordPress posts, pages, comments, users, and settings.

---

## 2. Starting and Stopping the Project

Run all commands from the root of the repository:

* Start the project (builds images if needed and launches all services):

  ```bash
  make
  ```

  *(or make up)*

* Stop the project (stops containers while keeping all website and database data intact):

  ```bash
  make down
  ```

* Restart after a VM reboot (preserves all existing posts, comments, and edits):

  ```bash
  make up
  ```

> Warning: Avoid running make fclean unless you want to permanently delete all website files and database records stored in /home/adeestev/data/.

---

## 3. Accessing the Website & Administration Panel

1. Open a web browser and navigate to:
   * Website: https://adeestev.42.fr
   * Administration Panel: https://adeestev.42.fr/wp-admin
2. Because the site uses a self-signed SSL/TLS certificate for local development, your browser will display a security warning. Accept the certificate risk/exception to proceed.
3. Logging in:
   * Use the Administrator account to manage pages, posts, themes, and site settings from /wp-admin.
   * Use the Regular User account to log in at https://adeestev.42.fr/wp-login.php and post comments on articles.

---

## 4. Locating and Managing Credentials

Credentials are separated into two locations on the host machine and are never hardcoded into container images:

* Non-sensitive settings (usernames, emails, database name, domain): Stored in srcs/.env.
* Sensitive passwords (MariaDB root password, MariaDB user password, WordPress passwords): Stored as plain text files inside the secrets/ directory at the root of the repository (e.g., secrets/db_password.txt, secrets/db_root_password.txt).

To change a password or username, update the corresponding file in secrets/ or srcs/.env. Note that WordPress and MariaDB credentials are initialized on first boot; to change them on an already-initialized stack, update them via the WordPress Admin Panel or WP-CLI / MariaDB SQL commands.

---

## 5. Checking That Services Are Running Correctly

* Check container status:

  ```bash
  make ps
  ```

  All three services (mariadb, wordpress, nginx) should display "Up" (with mariadb showing healthy if a healthcheck is active), and only nginx should expose 0.0.0.0:443->443/tcp.

* Verify HTTPS is reachable and HTTP is blocked:

  ```bash
  curl -kI https://adeestev.42.fr   # Should return HTTP/1.1 200 OK
  curl -I http://adeestev.42.fr     # Should fail to connect on port 80
  ```

* Inspect container logs if something appears wrong:

  ```bash
  docker compose -f srcs/docker-compose.yml logs
  ```