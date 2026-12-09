# Guía de despliegue en AWS (E6)

Objetivo: dejar Metabase + PostgreSQL corriendo en una instancia EC2, accesibles desde internet con credenciales propias.

## Arquitectura

```
Usuario (navegador)
      │  http://IP-PUBLICA:4000
      ▼
┌─────────── EC2 (Ubuntu 24.04) ───────────┐
│  Docker Compose                          │
│   ├─ Metabase  (puerto 4000, público)    │
│   ├─ PostgreSQL (solo localhost)         │
│   └─ pgAdmin   (solo localhost, opcional)│
└──────────────────────────────────────────┘
Security Group: 22 (solo mi IP) · 4000 (abierto) · resto cerrado
```

## 1. Lanzar la instancia EC2

En la consola: **EC2 → Launch instance**.

| Campo | Valor |
| --- | --- |
| Nombre | `salud-corrientes` |
| Imagen (AMI) | Ubuntu Server 24.04 LTS |
| Tipo | `t3.medium` (4 GB). Si el plan gratuito no lo permite, probar `t3.small` |
| Key pair | Crear uno nuevo (`.pem`) y guardarlo bien |
| Almacenamiento | 20 GB gp3 |

Security Group (reglas de entrada):

| Puerto | Origen | Para qué |
| --- | --- | --- |
| 22 (SSH) | Mi IP | Administrar el servidor |
| 4000 (TCP) | 0.0.0.0/0 | Metabase |

No abrir el 5432 ni el 5433: Postgres queda cerrado a internet.

## 2. Conectarse e instalar Docker

Desde PowerShell, en la carpeta del `.pem`:

```
ssh -i clave.pem ubuntu@IP-PUBLICA
```

Ya dentro del servidor:

```
sudo apt update
sudo apt install -y ca-certificates curl git
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker ubuntu
exit
```

Volver a entrar por SSH y comprobar: `docker compose version`.

## 3. Traer el proyecto

```
git clone <URL-DEL-REPO-DEL-GRUPO>
cd <carpeta-del-repo>/despliegue
```

La carpeta `despliegue/` debe tener `docker-compose.prod.yml`, `init/` (con los `.sql`) y `data/` (con los CSV).

## 4. Credenciales seguras

```
cp .env.example .env
nano .env
```

Reemplazar todas las contraseñas por valores generados con `openssl rand -base64 24`. El `.env` real no se sube a GitHub.

## 5. Levantar los servicios

```
docker compose -f docker-compose.prod.yml --env-file .env up -d
docker compose -f docker-compose.prod.yml ps
```

Deben figurar `salud_postgres` y `salud_metabase` en estado Up. Metabase tarda 2 a 3 minutos en arrancar la primera vez.

Verificar la carga de datos:

```
docker exec salud_postgres psql -U salud_admin -d salud_corrientes -c "\dt"
```

## 6. Probar desde afuera

Abrir `http://IP-PUBLICA:4000` desde el celular con datos móviles. Si carga, el criterio de aceptación (acceso desde afuera) está cumplido.

En Metabase, conectar la base con: host `postgres-db`, puerto `5432`, base `salud_corrientes`, y el usuario y contraseña del `.env`.

## 7. pgAdmin (opcional, solo para administrar)

```
docker compose -f docker-compose.prod.yml --env-file .env --profile admin up -d
```

Desde la PC, abrir un túnel SSH y entrar a `http://localhost:8080`:

```
ssh -i clave.pem -L 8080:localhost:8080 ubuntu@IP-PUBLICA
```

## 8. Costos y cuidados

- Apagar la instancia (**Stop**, no Terminate) cuando no se use. Los datos quedan en el disco.
- Al reiniciar una instancia sin IP elástica, la IP pública cambia. Con IP elástica queda fija, pero AWS cobra por las IPv4 públicas, así que conviene verificar el costo.
- Crear la alerta de presupuesto (Budgets → Zero spend budget) antes de lanzar nada.
- Los contenedores tienen `restart: unless-stopped`: vuelven solos al prender la instancia.

## 9. Problemas comunes

| Síntoma | Qué revisar |
| --- | --- |
| No carga `:4000` | Security Group (puerto 4000), `docker compose ps`, esperar 3 minutos |
| `permission denied` con docker | Cerrar y reabrir la sesión SSH tras el `usermod` |
| Metabase no conecta a Postgres | Host debe ser `postgres-db` y puerto `5432` |
| Las tablas no existen | Los `.sql` de `init/` solo corren con el volumen vacío: recrear con `down -v` |
