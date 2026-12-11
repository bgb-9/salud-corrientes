-- NIVEL 1: Catálogos independientes
\copy oltp.sexo FROM '/data/sexo.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\copy oltp.rango_etario FROM '/data/rango_etario.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\copy oltp.saps FROM '/data/saps.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\copy oltp.grupo_patologia FROM '/data/grupo_patologia.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\copy oltp.servicio FROM '/data/servicio.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\copy oltp.vacuna FROM '/data/vacuna.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\copy oltp.prestacion_enfermeria FROM '/data/prestacion_enfermeria.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\copy oltp.prestacion_odontologica FROM '/data/prestacion_odontologica.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');

-- NIVEL 2: Catálogos dependientes y puente N:N
\copy oltp.patologia FROM '/data/patologia.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\copy oltp.saps_servicio FROM '/data/saps_servicio.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');

-- NIVEL 3: Tablas de hechos
\copy oltp.consulta_patologia FROM '/data/consulta_patologia.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\copy oltp.inmunizacion FROM '/data/inmunizacion.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\copy oltp.consulta_medica FROM '/data/consulta_medica.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\copy oltp.consulta_odontologica FROM '/data/consulta_odontologica.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');
\copy oltp.practica_enfermeria FROM '/data/practica_enfermeria.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8');