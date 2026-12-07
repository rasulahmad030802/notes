# LimeSurvey Installation and Configuration Guide - Linux Server

> Step-by-step setup notes for deploying LimeSurvey on a Debian or Ubuntu server with Apache2, MySQL, and PHP 8.0, including file permissions and common PHP module fixes.

---

## Table of Contents

- [1. Base Server Preparation](#1-base-server-preparation)
- [2. Install Required PHP 8.0 Modules](#2-install-required-php-80-modules)
- [3. Configure Apache2 Virtual Host](#3-configure-apache2-virtual-host)
- [4. Configure MySQL Database](#4-configure-mysql-database)
- [5. Deploy Files and Set Permissions](#5-deploy-files-and-set-permissions)
- [6. Web Installer Database Settings](#6-web-installer-database-settings)
- [7. Common Errors and Troubleshooting](#7-common-errors-and-troubleshooting)

---

## 1. Base Server Preparation

Update system packages and install the OpenSSH client:

```bash
sudo apt-get update
sudo apt-get upgrade -y
sudo apt-get install -y openssh-client
```

---

## 2. Install Required PHP 8.0 Modules

Install the PHP CLI and extensions required by LimeSurvey:

```bash
sudo apt install -y \
  php8.0-cli \
  php8.0-common \
  php8.0-mysql \
  php8.0-zip \
  php8.0-gd \
  php8.0-mbstring \
  php8.0-curl \
  php8.0-xml \
  php8.0-bcmath
```

---

## 3. Configure Apache2 Virtual Host

Create or move the `lime.conf` configuration file into Apache's `sites-available` directory:

```bash
sudo mv lime.conf /etc/apache2/sites-available/
sudo nano /etc/apache2/sites-available/lime.conf
```

Add the following virtual host configuration (replace `www.example-survey.com` with your domain):

```apache
<VirtualHost *:80>
    ServerName [www.example-survey.com](https://www.example-survey.com)
    DocumentRoot /var/www/html

    <Directory /var/www/html>
        AllowOverride All
        Require all granted
    </Directory>
</VirtualHost>
```

Disable the default site, enable `lime.conf` and `mod_rewrite`, then reload Apache:

```bash
sudo a2dissite 000-default.conf
sudo a2ensite lime.conf
sudo a2enmod rewrite
sudo systemctl reload apache2
```

---

## 4. Configure MySQL Database

Log in to the MySQL shell:

```bash
sudo mysql -u root -p
```

Create the database, user, and privileges (replace `YOUR_STRONG_PASSWORD` with a secure password):

```sql
CREATE DATABASE limedb;
CREATE USER 'limeuser'@'localhost' IDENTIFIED BY 'YOUR_STRONG_PASSWORD';
GRANT ALL PRIVILEGES ON limedb.* TO 'limeuser'@'localhost';
FLUSH PRIVILEGES;
EXIT;
```

---

## 5. Deploy Files and Set Permissions

Copy your extracted LimeSurvey files (and any custom `assets`) into the web root:

```bash
sudo cp -r assets /var/www/html/
```

Set restrictive permissions across `/var/www/html/`, then grant read, write, and execute access to the required LimeSurvey directories:

```bash
sudo chmod -R o-rwx /var/www/html/
sudo chmod -R -w /var/www/html/
sudo chmod -R 770 /var/www/html/application/config
sudo chmod -R 770 /var/www/html/tmp
sudo chmod -R 770 /var/www/html/upload
```

> **Note:** Ensure the web root is owned by the appropriate web server group (typically `www-data` on Ubuntu and Debian) so Apache can write to `config`, `tmp`, and `upload`.

---

## 6. Web Installer Database Settings

Use the following parameters during the LimeSurvey web setup wizard:

| Parameter | Value |
| :--- | :--- |
| **Database Host** | `localhost` |
| **Database Name** | `limedb` |
| **Database User** | `limeuser` |
| **Database Password** | `YOUR_STRONG_PASSWORD` |
| **Table Prefix** | `lime_` |

---

## 7. Common Errors and Troubleshooting

### Missing `mb_ereg_replace` or `mbstring` Module Error

If LimeSurvey fails with an undefined function error referencing `mb_ereg_replace` or missing multibyte string support:

1. Verify that `php8.0-mbstring` is installed and enabled:

```bash
sudo apt install -y php8.0-mbstring
sudo phpenmod mbstring
sudo systemctl restart apache2
```

2. Confirm the module is active:

```bash
php -m | grep -i mbstring
```

- **Reference:** [How to Enable mbstring in PHP - PHPKB](https://www.phpkb.com/kb/article/how-to-enable-mbstring-in-php-46.html)