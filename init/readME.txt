Carpeta init/
 
Cualquier .sql que se ponga acá se ejecuta UNA SOLA VEZ, en orden alfabético,
cuando el volumen de Postgres está vacío.
 
Scripts incluidos (en orden de ejecución):
  00_crear_base_metabase.sql   Crea la base "metabase" (usuarios y dashboards de Metabase)
  01_schema_oltp.sql           Crea el schema oltp: catálogos, tabla puente N:N y hechos
  02_load_oltp.sql             Carga los CSV de ../data/ con \copy (se ven como /data/ en el contenedor)
  03_schema_dw.sql             Crea el schema olap (modelo estrella) y valida totales OLTP vs OLAP
 
Los CSV van en la carpeta ../data/ y el compose los monta en /data/ (solo lectura).
Ejemplo de ruta usada en 02_load_oltp.sql:
  \copy oltp.saps FROM '/data/saps.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
 
Los nombres con prefijo numérico importan: Postgres los ejecuta en orden alfabético
y cada script depende del anterior.
 
Si se cambian los scripts y hay que recargar todo desde cero (desde la carpeta despliegue/):
  docker compose -f docker-compose.prod.yml --env-file .env down -v
  docker compose -f docker-compose.prod.yml --env-file .env up -d
(el -v borra los volúmenes: se pierden los datos Y los usuarios y dashboards de Metabase)
