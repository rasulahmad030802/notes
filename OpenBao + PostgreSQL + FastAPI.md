# Key Management Demo — OpenBao, PostgreSQL & FastAPI

![Ubuntu](https://img.shields.io/badge/Ubuntu-VM-E95420?style=flat-square&logo=ubuntu&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose_v2-2496ED?style=flat-square&logo=docker&logoColor=white)
![OpenBao](https://img.shields.io/badge/OpenBao-Transit_Engine-0F766E?style=flat-square)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16_Alpine-4169E1?style=flat-square&logo=postgresql&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-0.115.6-009688?style=flat-square&logo=fastapi&logoColor=white)
![Encryption](https://img.shields.io/badge/Cipher-AES--256--GCM-1E293B?style=flat-square)

> **End-to-end Encryption-as-a-Service (EaaS) prototype** demonstrating centralized cryptographic key management with **OpenBao** so sensitive records are never stored as plaintext in **PostgreSQL**.

---

## Overview & Architecture

```text
┌──────────┐   POST /store    ┌──────────────────┐   Encrypt / Decrypt   ┌───────────────────────┐
│  Client  │ ───────────────▶ │   FastAPI App    │ ◀───────────────────▶ │  OpenBao (Transit)    │
│  (curl)  │ ◀─────────────── │   (Port 8000)    │     AES-256-GCM       │  demo-key (Port 8200) │
└──────────┘  GET /decrypt/1  └────────┬─────────┘                       └───────────────────────┘
                                       │
                                       │ Store / Fetch Ciphertext Only
                                       ▼
                              ┌──────────────────┐
                              │  PostgreSQL 16   │
                              │  keydb (5432)    │
                              │  vault:v1:...    │
                              └──────────────────┘
```

| Service | Container Name | Image | Port | Role |
| :--- | :--- | :--- | :---: | :--- |
| **OpenBao** | `openbao` | `openbao/openbao:latest` | `8200` | Centralized KMS & Transit encryption engine (`aes256-gcm96`) |
| **PostgreSQL** | `keydb` | `postgres:16-alpine` | `5432` | Persistent database storing only `vault:v1:...` ciphertexts |
| **FastAPI** | `keymanagement-app` | `key-management-demo-app` | `8000` | REST API bridging client requests, OpenBao, and PostgreSQL |

---

## Prerequisites & VM Setup

1. **Ubuntu VM Deployment:** Create and start an Ubuntu virtual machine in VirtualBox.
2. **NAT Port Forwarding:** In VirtualBox go to **Settings -> Network -> Advanced -> Port Forwarding** and map Guest SSH port `22` to a Host port (e.g., `2222`):

| Name | Protocol | Host IP | Host Port | Guest IP | Guest Port |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `SSH` | TCP | `127.0.0.1` | `2222` | *(empty)* | `22` |

3. **Connect via SSH:**

```bash
ssh -p 2222 vboxuser@127.0.0.1
```

---

## Step 1: Install Docker & Docker Compose

Install Docker Engine and Docker Compose v2, then enable and verify the service:

```bash
sudo apt update && sudo apt install -y docker.io docker-compose-v2
sudo systemctl enable --now docker
```

Verify installation:

```bash
sudo docker --version
docker compose version
sudo systemctl status docker --no-pager
```

> [!TIP]
> To run Docker commands without `sudo`, add your user to the `docker` group and reconnect your SSH session:
> ```bash
> sudo usermod -aG docker $USER
> ```

---

## Step 2: Create Project Directory Structure

Create the workspace and application subdirectory:

```bash
mkdir -p ~/key-management-demo/app
cd ~/key-management-demo
```

Final project layout:

```text
key-management-demo/
├── docker-compose.yml      # Multi-container orchestration
└── app/
    ├── Dockerfile          # Python 3.12 FastAPI container image
    ├── requirements.txt    # Pinned Python dependencies
    └── main.py             # Encryption, storage, and decryption API
```

---

## Step 3: Configuration & Application Files

### 3.1. `docker-compose.yml`

```bash
cat > docker-compose.yml <<'EOF'
services:
  openbao:
    image: openbao/openbao:latest
    container_name: openbao
    command: server -dev -dev-listen-address=0.0.0.0:8200 -dev-root-token-id=root
    ports:
      - "8200:8200"
    restart: unless-stopped

  db:
    image: postgres:16-alpine
    container_name: keydb
    environment:
      POSTGRES_DB: keymanagement
      POSTGRES_USER: appuser
      POSTGRES_PASSWORD: demo-password-2026
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U appuser -d keymanagement"]
      interval: 5s
      timeout: 3s
      retries: 10
    restart: unless-stopped

  app:
    build: ./app
    container_name: keymanagement-app
    ports:
      - "8000:8000"
    environment:
      BAO_ADDR: http://openbao:8200
      BAO_TOKEN: root
      DB_HOST: db
      DB_NAME: keymanagement
      DB_USER: appuser
      DB_PASSWORD: demo-password-2026
    depends_on:
      - openbao
      - db
    restart: unless-stopped

volumes:
  postgres_data:
EOF
```

Validate Compose syntax:

```bash
docker compose config
```

---

### 3.2. `app/Dockerfile`

```bash
cat > app/Dockerfile <<'EOF'
FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY main.py .
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
EOF
```

---

### 3.3. `app/requirements.txt`

```bash
cat > app/requirements.txt <<'EOF'
fastapi==0.115.6
uvicorn
requests
psycopg2-binary
EOF
```

---

### 3.4. `app/main.py`

```bash
cat > app/main.py <<'EOF'
import os
import time
import base64
import requests
import psycopg2
from fastapi import FastAPI
from pydantic import BaseModel

app = FastAPI(title="Key Management Demo")

BAO = os.getenv("BAO_ADDR")
TOKEN = os.getenv("BAO_TOKEN")
HEADERS = {"X-Vault-Token": TOKEN}

def db():
    return psycopg2.connect(
        host=os.getenv("DB_HOST"),
        dbname=os.getenv("DB_NAME"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD")
    )

@app.on_event("startup")
def startup():
    for _ in range(40):
        try:
            requests.get(f"{BAO}/v1/sys/health", timeout=2)
            break
        except requests.RequestException:
            time.sleep(2)
    else:
        raise RuntimeError("OpenBao unavailable")

    r = requests.post(
        f"{BAO}/v1/sys/mounts/transit",
        headers=HEADERS,
        json={"type": "transit"}
    )
    if r.status_code not in (200, 204, 400):
        r.raise_for_status()

    r = requests.post(
        f"{BAO}/v1/transit/keys/demo-key",
        headers=HEADERS,
        json={"type": "aes256-gcm96"}
    )
    if r.status_code not in (200, 204, 400):
        r.raise_for_status()

    for _ in range(30):
        try:
            with db() as conn:
                with conn.cursor() as cur:
                    cur.execute("""
                        CREATE TABLE IF NOT EXISTS records (
                            id SERIAL PRIMARY KEY,
                            encrypted_data TEXT NOT NULL
                        )
                    """)
            break
        except psycopg2.OperationalError:
            time.sleep(2)
    else:
        raise RuntimeError("Database unavailable")

class Record(BaseModel):
    text: str

@app.get("/")
def home():
    return {"status": "running", "service": "Key Management Demo"}

@app.post("/store")
def store(record: Record):
    plaintext = base64.b64encode(
        record.text.encode()
    ).decode()

    result = requests.post(
        f"{BAO}/v1/transit/encrypt/demo-key",
        headers=HEADERS,
        json={"plaintext": plaintext}
    )
    result.raise_for_status()
    ciphertext = result.json()["data"]["ciphertext"]

    with db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "INSERT INTO records (encrypted_data) VALUES (%s) RETURNING id",
                (ciphertext,)
            )
            record_id = cur.fetchone()[0]

    return {"id": record_id, "encrypted_data": ciphertext}

@app.get("/records")
def records():
    with db() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT id, encrypted_data FROM records ORDER BY id")
            rows = cur.fetchall()

    return [
        {"id": row[0], "encrypted_data": row[1]}
        for row in rows
    ]

@app.get("/decrypt/{record_id}")
def decrypt(record_id: int):
    with db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT encrypted_data FROM records WHERE id = %s",
                (record_id,)
            )
            row = cur.fetchone()

    if not row:
        return {"error": "Record not found"}

    result = requests.post(
        f"{BAO}/v1/transit/decrypt/demo-key",
        headers=HEADERS,
        json={"ciphertext": row[0]}
    )
    result.raise_for_status()

    plaintext = base64.b64decode(
        result.json()["data"]["plaintext"]
    ).decode()

    return {"id": record_id, "decrypted_text": plaintext}
EOF
```

---

## Step 4: Build & Launch Services

Build the FastAPI container and start the entire stack in detached mode:

```bash
sudo docker compose up -d --build
sudo docker compose ps
```

Expected container status:

```text
NAME                IMAGE                     SERVICE   STATUS                   PORTS
keydb               postgres:16-alpine        db        Up (healthy)             5432/tcp
keymanagement-app   key-management-demo-app   app       Up                       0.0.0.0:8000->8000/tcp
openbao             openbao/openbao:latest    openbao   Up                       0.0.0.0:8200->8200/tcp
```

---

## Step 5: Verify Encryption, Decryption & Database Storage

Run the full end-to-end verification sequence:

```bash
# 1. Health check
curl -s http://localhost:8000/ && echo ""

# 2. Encrypt and store a secret
curl -s -X POST http://localhost:8000/store \
  -H "Content-Type: application/json" \
  -d '{"text": "Test secret data 2026"}' && echo ""

# 3. List stored records (ciphertext only)
curl -s http://localhost:8000/records && echo ""

# 4. Decrypt record #1 via OpenBao
curl -s http://localhost:8000/decrypt/1 && echo ""

# 5. Inspect PostgreSQL directly to confirm no plaintext is stored
sudo docker exec keydb psql -U appuser -d keymanagement -c "SELECT * FROM records;"
```

### Expected Output

```json
{"status":"running","service":"Key Management Demo"}
{"id":1,"encrypted_data":"vault:v1:..."}
[{"id":1,"encrypted_data":"vault:v1:..."}]
{"id":1,"decrypted_text":"Test secret data 2026"}
```

```text
 id |                                encrypted_data
----+-------------------------------------------------------------------------------
  1 | vault:v1:...
(1 row)
```

---

## API Reference

| Method | Endpoint | Description |
| :---: | :--- | :--- |
| `GET` | `/` | Check API service status |
| `POST` | `/store` | Encrypt input `text` with OpenBao (`demo-key`) and save ciphertext to PostgreSQL |
| `GET` | `/records` | Return all database rows in encrypted (`vault:v1:...`) format |
| `GET` | `/decrypt/{record_id}` | Fetch ciphertext by ID and decrypt via OpenBao Transit engine |
| `GET` | `/docs` | Interactive FastAPI Swagger UI |

---

## Security Notes

> [!IMPORTANT]
> This setup is designed for **local demonstration and learning**:
> - **Dev Mode (`-dev`):** OpenBao stores keys in memory. Restarting the `openbao` container resets `demo-key`, making previously encrypted PostgreSQL rows undecryptable. Use persistent storage (`raft` or `file`) with proper init/unseal in production.
> - **Credentials:** Replace hardcoded `BAO_TOKEN: root` and `POSTGRES_PASSWORD` with `.env` secrets, AppRole authentication, and least-privilege OpenBao policies.