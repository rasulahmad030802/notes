# GLPI IT Asset Management Deployment Guide

Simple Docker Compose setup for running GLPI 11 and MySQL 8.4 in Google Cloud Shell.

## Stack

- **Application:** `glpi/glpi:11.0.8`
- **Database:** `mysql:8.4`
- **Exposed Port:** `8080`

## Step 1: Create the Project Directory

Open Google Cloud Shell and run:

```bash
mkdir -p ~/glpi-lab && cd ~/glpi-lab
```

## Step 2: Create Configuration Files

Inside `~/glpi-lab`, create the two files below.

### `.env`

```env
GLPI_DB_HOST=db
GLPI_DB_PORT=3306
GLPI_DB_NAME=glpi
GLPI_DB_USER=glpi
GLPI_DB_PASSWORD=GLPI-Lab-2026!
```

### `compose.yml`

```yaml
services:
  db:
    image: mysql:8.4
    container_name: glpi-db
    restart: unless-stopped
    environment:
      MYSQL_RANDOM_ROOT_PASSWORD: "yes"
      MYSQL_DATABASE: ${GLPI_DB_NAME}
      MYSQL_USER: ${GLPI_DB_USER}
      MYSQL_PASSWORD: ${GLPI_DB_PASSWORD}
    volumes:
      - glpi_db_data:/var/lib/mysql

  glpi:
    image: glpi/glpi:11.0.8
    container_name: glpi-app
    restart: unless-stopped
    depends_on:
      - db
    env_file:
      - .env
    ports:
      - "8080:80"
    volumes:
      - glpi_data:/var/glpi

volumes:
  glpi_db_data:
  glpi_data:
```

## Step 3: Start the Containers

Pull the images and launch the services in detached mode:

```bash
docker compose up -d
```

Check container status:

```bash
docker compose ps
```

## Step 4: Access GLPI

1. Click **Web Preview** in the top right corner of Google Cloud Shell.
2. Select **Change port**, enter `8080`, and click **Change and Preview**.
3. Sign in with the default credentials:
   - **Username:** `glpi`
   - **Password:** `glpi`

> Change the default `glpi` account password and `GLPI_DB_PASSWORD` before using this outside a lab environment.

## Useful Commands

View live logs:

```bash
docker compose logs -f
```

Stop containers while keeping data:

```bash
docker compose down
```

Stop containers and remove volumes:

```bash
docker compose down -v
```