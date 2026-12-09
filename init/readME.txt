Carpeta init/
Cualquier .sql que se ponga acá se ejecuta UNA SOLA VEZ, en orden alfabético,
cuando el volumen de Postgres está vacío.

Orden previsto:
  00_crear_base_metabase.sql   (ya incluido)
  10_schema.sql                (CREATE TABLE de catálogos y hechos; lo arma quien hace E3)
  20_carga.sql                 (COPY desde /data/*.csv; lo arma quien hace E3)

Los CSV van en la carpeta ../data/ (se ven dentro del contenedor como /data/).
Ejemplo de carga en 20_carga.sql:
  COPY saps FROM '/data/saps.csv' WITH (FORMAT csv, HEADER true);

Si se cambian los scripts y hay que recargar todo desde cero:
  docker compose -f docker-compose.prod.yml --env-file .env down -v
  docker compose -f docker-compose.prod.yml --env-file .env up -d
(el -v borra los volúmenes: se pierden los datos Y los dashboards de Metabase)
