# Salud Corrientes: Atención Primaria de la Salud en la Ciudad de Corrientes

Trabajo final de Base de Datos. Toma los datos abiertos de la Secretaría de Salud de la Municipalidad de Corrientes, los organiza en una base relacional en PostgreSQL, construye un modelo analítico en estrella y los publica en un tablero de Metabase desplegado en AWS.

- **Fuente:** [Portal de Datos Abiertos de Corrientes](https://datos.ciudaddecorrientes.gov.ar) (consultas médicas, patologías CIE-10, odontología, enfermería e inmunización de los SAPS).
- **Corte de datos:** 04/12/2026, con más de 230.000 registros entre 2020 y 2026.
- **Tablero en línea:** http://54.87.31.151:4000

> La IP pública cambia si la instancia se detiene y se vuelve a iniciar. Si el link no responde, verificar que la instancia esté en ejecución.
> Las credenciales de acceso al tablero se entregan en el informe, no en este repositorio.

## Arquitectura

```
Usuario (navegador)
      |  http://IP-PUBLICA:4000
      v
+---------------- EC2 (Ubuntu 24.04, t3.small) ----------------+
|  Docker Compose                                              |
|   +- Metabase      (puerto 4000, público)                    |
|   +- PostgreSQL 16 (solo localhost)                          |
|   +- pgAdmin       (opcional, solo localhost)                |
+--------------------------------------------------------------+
Security Group: 22 (SSH, solo IP del administrador) · 4000 (Metabase)
```

PostgreSQL no se expone a internet: solo Metabase lo alcanza, por la red interna de Docker.

## Estructura del repositorio

```
data/         CSV limpios (catálogos y hechos) y descripción del modelo
init/         Scripts SQL que Postgres ejecuta al crear la base por primera vez
despliegue/   docker-compose.prod.yml, env.example y guía DESPLIEGUE.md
```

## Modelo de datos

- **Schema `oltp`:** modelo relacional normalizado, con 9 catálogos, la relación N:N `saps_servicio` y 5 tablas de hechos (consulta de patologías, consulta médica, odontología, enfermería e inmunización).
- **Schema `olap`:** modelo en estrella, con 9 dimensiones y 5 tablas de hechos. Al final de `03_schema_dw.sql` se comparan los totales entre `oltp` y `olap` para controlar la integridad.

## Scripts de `init/`

Se ejecutan en orden, una sola vez, con el volumen de Postgres vacío:

| Archivo | Qué hace |
| --- | --- |
| `00_crear_base_metabase.sql` | Crea la base donde Metabase guarda sus datos |
| `01_schema_oltp.sql` | Crea el schema relacional |
| `02_load_oltp.sql` | Carga los CSV de `data/` |
| `03_schema_dw.sql` | Crea el modelo estrella y valida totales |

## Despliegue

La guía completa, con el paso a paso de EC2, Security Group, Docker y problemas comunes, está en [`despliegue/DESPLIEGUE.md`](despliegue/DESPLIEGUE.md). En resumen:

```bash
git clone https://github.com/bgb-9/salud-corrientes.git
cd salud-corrientes/despliegue
cp env.example .env        # completar contraseñas propias
docker compose -f docker-compose.prod.yml --env-file .env up -d
```

Metabase queda disponible en el puerto 4000 después de unos minutos. Para conectar la base: host `postgres-db`, puerto `5432`, base `salud_corrientes` y schema `olap`.

## Seguridad

- PostgreSQL escucha solo en `127.0.0.1` y ningún puerto de base de datos está abierto en el Security Group.
- Las contraseñas viven en `.env`, que está en `.gitignore`. El repositorio solo contiene `env.example` con valores de relleno.
- SSH está restringido a la IP del administrador.
- Quienes solo consultan el tablero usan un usuario de Metabase sin permisos de administrador.

## Costos

Detener la instancia cuando no se use (**Stop**, nunca **Terminate**). Los datos quedan en el disco y los contenedores arrancan solos al volver a iniciarla.

## Tecnologías

PostgreSQL 16, Metabase, Docker y Docker Compose, AWS EC2 (Ubuntu 24.04).
