-- =========================================================
-- CONSIGNA 2: Modelo Estrella Analítico (Schema: olap)
-- =========================================================

CREATE SCHEMA IF NOT EXISTS olap;

-- ---------------------------------------------------------
-- BLOQUE 1: Dimensiones enriquecidas (desnormalización y NULLs)
-- ---------------------------------------------------------

-- 1.1 Dimensión Patología (desnormaliza patologia + grupo_patologia)
DROP TABLE IF EXISTS olap.dim_patologia CASCADE;
CREATE TABLE olap.dim_patologia AS
SELECT
    p.codigo_cie10,
    p.descripcion AS patologia,
    COALESCE(gp.id_grupo_patologia, -1) AS id_grupo_patologia,
    COALESCE(gp.nombre, 'Sin grupo asignado') AS grupo_patologia
FROM oltp.patologia p
LEFT JOIN oltp.grupo_patologia gp
    ON p.id_grupo_patologia = gp.id_grupo_patologia;

-- 1.2 Dimensión SAPS (enriquecida con servicios sin duplicar filas)
DROP TABLE IF EXISTS olap.dim_saps CASCADE;
CREATE TABLE olap.dim_saps AS
SELECT
    s.id_saps,
    s.nombre,
    COALESCE(s.barrio, 'Sin dato') AS barrio,
    COALESCE(s.direccion, 'Sin dato') AS direccion,
    s.latitud,
    s.longitud,
    COALESCE(s.tiene_coordenadas, FALSE) AS tiene_coordenadas,
    COALESCE(ss.cantidad_servicios, 0) AS cantidad_servicios,
    COALESCE(ss.tiene_clinica_medica, FALSE) AS tiene_clinica_medica,
    COALESCE(ss.tiene_emergencias, FALSE) AS tiene_emergencias,
    COALESCE(ss.tiene_enfermeria, FALSE) AS tiene_enfermeria,
    COALESCE(ss.tiene_odontologia, FALSE) AS tiene_odontologia,
    COALESCE(ss.tiene_pediatria, FALSE) AS tiene_pediatria
FROM oltp.saps s
LEFT JOIN (
    SELECT
        id_saps,
        COUNT(DISTINCT id_servicio) AS cantidad_servicios,
        BOOL_OR(id_servicio = 5) AS tiene_clinica_medica,
        BOOL_OR(id_servicio = 7) AS tiene_emergencias,
        BOOL_OR(id_servicio = 8) AS tiene_enfermeria,
        BOOL_OR(id_servicio = 15) AS tiene_odontologia,
        BOOL_OR(id_servicio = 18) AS tiene_pediatria
    FROM oltp.saps_servicio
    WHERE id_servicio <> 12 -- excluye 'NO INFORMADO'
    GROUP BY id_saps
) ss ON s.id_saps = ss.id_saps;

-- 1.3 Dimensión Prestación Odontológica (enfoque preventivo vs. curativo/urgencia)
DROP TABLE IF EXISTS olap.dim_prestacion_odontologica CASCADE;
CREATE TABLE olap.dim_prestacion_odontologica AS
SELECT
    codigo_prestacion,
    COALESCE(detalle, 'Sin detalle') AS detalle,
    CASE
        WHEN codigo_prestacion IN ('0501', '0502', '0503', '0504', '0505', '0506', '0701') THEN 'Preventivo'
        WHEN codigo_prestacion IN ('0101', '0105', '0901') THEN 'Consulta / Diagnóstico'
        WHEN codigo_prestacion = '0104' THEN 'Urgencia'
        WHEN codigo_prestacion IN ('0216', '0301', '0302', '0305', '0704') THEN 'Curativo / Restaurador'
        WHEN codigo_prestacion IN ('040201', '040202', '040301', '040302') THEN 'Prótesis / Rehabilitación'
        WHEN codigo_prestacion IN ('1001', '1009') THEN 'Extracción / Cirugía'
        ELSE 'No informado / Sin detalle'
    END AS tipo_atencion
FROM oltp.prestacion_odontologica;

-- ---------------------------------------------------------
-- BLOQUE 2: Dimensiones catálogo simples
-- ---------------------------------------------------------

DROP TABLE IF EXISTS olap.dim_sexo CASCADE;
CREATE TABLE olap.dim_sexo AS
SELECT
    id_sexo,
    codigo,
    descripcion AS sexo
FROM oltp.sexo;

DROP TABLE IF EXISTS olap.dim_rango_etario CASCADE;
CREATE TABLE olap.dim_rango_etario AS
SELECT
    id_rango_etario,
    descripcion AS rango_etario
FROM oltp.rango_etario;

DROP TABLE IF EXISTS olap.dim_servicio CASCADE;
CREATE TABLE olap.dim_servicio AS
SELECT
    id_servicio,
    nombre AS servicio
FROM oltp.servicio;

DROP TABLE IF EXISTS olap.dim_vacuna CASCADE;
CREATE TABLE olap.dim_vacuna AS
SELECT
    id_vacuna,
    nombre AS vacuna
FROM oltp.vacuna;

DROP TABLE IF EXISTS olap.dim_prestacion_enfermeria CASCADE;
CREATE TABLE olap.dim_prestacion_enfermeria AS
SELECT
    id_prestacion_enfermeria,
    tipo AS prestacion_enfermeria
FROM oltp.prestacion_enfermeria;

-- ---------------------------------------------------------
-- BLOQUE 3: Dimensión Calendario (dim_fecha)
-- ---------------------------------------------------------

DROP TABLE IF EXISTS olap.dim_fecha CASCADE;
CREATE TABLE olap.dim_fecha AS
WITH fechas_unicas AS (
    SELECT DISTINCT fecha FROM oltp.consulta_patologia
    UNION
    SELECT DISTINCT fecha FROM oltp.inmunizacion
    UNION
    SELECT DISTINCT fecha FROM oltp.consulta_medica
    UNION
    SELECT DISTINCT fecha FROM oltp.consulta_odontologica
    UNION
    SELECT DISTINCT fecha FROM oltp.practica_enfermeria
)
SELECT
    fecha,
    EXTRACT(YEAR FROM fecha)::INT AS anio,
    EXTRACT(QUARTER FROM fecha)::INT AS trimestre,
    EXTRACT(MONTH FROM fecha)::INT AS mes,
    CASE EXTRACT(MONTH FROM fecha)::INT
        WHEN 1 THEN 'Enero' WHEN 2 THEN 'Febrero' WHEN 3 THEN 'Marzo'
        WHEN 4 THEN 'Abril' WHEN 5 THEN 'Mayo' WHEN 6 THEN 'Junio'
        WHEN 7 THEN 'Julio' WHEN 8 THEN 'Agosto' WHEN 9 THEN 'Septiembre'
        WHEN 10 THEN 'Octubre' WHEN 11 THEN 'Noviembre' WHEN 12 THEN 'Diciembre'
    END AS nombre_mes,
    EXTRACT(ISODOW FROM fecha)::INT AS dia_semana_num,
    CASE EXTRACT(ISODOW FROM fecha)::INT
        WHEN 1 THEN 'Lunes' WHEN 2 THEN 'Martes' WHEN 3 THEN 'Miércoles'
        WHEN 4 THEN 'Jueves' WHEN 5 THEN 'Viernes' WHEN 6 THEN 'Sábado'
        WHEN 7 THEN 'Domingo'
    END AS dia_semana,
    CASE
        WHEN EXTRACT(MONTH FROM fecha)::INT IN (12, 1, 2) THEN 'Verano'
        WHEN EXTRACT(MONTH FROM fecha)::INT IN (3, 4, 5) THEN 'Otoño'
        WHEN EXTRACT(MONTH FROM fecha)::INT IN (6, 7, 8) THEN 'Invierno'
        ELSE 'Primavera'
    END AS estacion
FROM fechas_unicas
ORDER BY fecha;

-- ---------------------------------------------------------
-- BLOQUE 4: Tablas de Hechos (fact_*)
-- ---------------------------------------------------------

DROP TABLE IF EXISTS olap.fact_consulta_patologia CASCADE;
CREATE TABLE olap.fact_consulta_patologia AS
SELECT
    id_consulta_patologia,
    id_saps,
    fecha,
    codigo_cie10,
    id_rango_etario,
    id_sexo,
    COALESCE(cantidad, 0) AS cantidad
FROM oltp.consulta_patologia;

DROP TABLE IF EXISTS olap.fact_inmunizacion CASCADE;
CREATE TABLE olap.fact_inmunizacion AS
SELECT
    id_inmunizacion,
    id_saps,
    fecha,
    id_vacuna,
    COALESCE(cantidad, 0) AS cantidad
FROM oltp.inmunizacion;

DROP TABLE IF EXISTS olap.fact_consulta_medica CASCADE;
CREATE TABLE olap.fact_consulta_medica AS
SELECT
    id_consulta_medica,
    id_saps,
    fecha,
    id_servicio,
    id_rango_etario,
    id_sexo,
    COALESCE(cantidad, 0) AS cantidad
FROM oltp.consulta_medica;

DROP TABLE IF EXISTS olap.fact_consulta_odontologica CASCADE;
CREATE TABLE olap.fact_consulta_odontologica AS
SELECT
    id_consulta_odontologica,
    id_saps,
    fecha,
    id_servicio,
    turno,
    codigo_prestacion,
    id_rango_etario,
    id_sexo,
    COALESCE(cantidad, 0) AS cantidad
FROM oltp.consulta_odontologica;

DROP TABLE IF EXISTS olap.fact_practica_enfermeria CASCADE;
CREATE TABLE olap.fact_practica_enfermeria AS
SELECT
    id_practica_enfermeria,
    id_saps,
    fecha,
    id_servicio,
    id_prestacion_enfermeria,
    COALESCE(cantidad, 0) AS cantidad
FROM oltp.practica_enfermeria;

-- ---------------------------------------------------------
-- BLOQUE 5: Claves Primarias y Foráneas (para detección en Metabase)
-- ---------------------------------------------------------

ALTER TABLE olap.dim_patologia ADD PRIMARY KEY (codigo_cie10);
ALTER TABLE olap.dim_saps ADD PRIMARY KEY (id_saps);
ALTER TABLE olap.dim_prestacion_odontologica ADD PRIMARY KEY (codigo_prestacion);
ALTER TABLE olap.dim_sexo ADD PRIMARY KEY (id_sexo);
ALTER TABLE olap.dim_rango_etario ADD PRIMARY KEY (id_rango_etario);
ALTER TABLE olap.dim_servicio ADD PRIMARY KEY (id_servicio);
ALTER TABLE olap.dim_vacuna ADD PRIMARY KEY (id_vacuna);
ALTER TABLE olap.dim_prestacion_enfermeria ADD PRIMARY KEY (id_prestacion_enfermeria);
ALTER TABLE olap.dim_fecha ADD PRIMARY KEY (fecha);

ALTER TABLE olap.fact_consulta_patologia
    ADD PRIMARY KEY (id_consulta_patologia),
    ADD FOREIGN KEY (id_saps) REFERENCES olap.dim_saps(id_saps),
    ADD FOREIGN KEY (fecha) REFERENCES olap.dim_fecha(fecha),
    ADD FOREIGN KEY (codigo_cie10) REFERENCES olap.dim_patologia(codigo_cie10),
    ADD FOREIGN KEY (id_rango_etario) REFERENCES olap.dim_rango_etario(id_rango_etario),
    ADD FOREIGN KEY (id_sexo) REFERENCES olap.dim_sexo(id_sexo);

ALTER TABLE olap.fact_inmunizacion
    ADD PRIMARY KEY (id_inmunizacion),
    ADD FOREIGN KEY (id_saps) REFERENCES olap.dim_saps(id_saps),
    ADD FOREIGN KEY (fecha) REFERENCES olap.dim_fecha(fecha),
    ADD FOREIGN KEY (id_vacuna) REFERENCES olap.dim_vacuna(id_vacuna);

ALTER TABLE olap.fact_consulta_medica
    ADD PRIMARY KEY (id_consulta_medica),
    ADD FOREIGN KEY (id_saps) REFERENCES olap.dim_saps(id_saps),
    ADD FOREIGN KEY (fecha) REFERENCES olap.dim_fecha(fecha),
    ADD FOREIGN KEY (id_servicio) REFERENCES olap.dim_servicio(id_servicio),
    ADD FOREIGN KEY (id_rango_etario) REFERENCES olap.dim_rango_etario(id_rango_etario),
    ADD FOREIGN KEY (id_sexo) REFERENCES olap.dim_sexo(id_sexo);

ALTER TABLE olap.fact_consulta_odontologica
    ADD PRIMARY KEY (id_consulta_odontologica),
    ADD FOREIGN KEY (id_saps) REFERENCES olap.dim_saps(id_saps),
    ADD FOREIGN KEY (fecha) REFERENCES olap.dim_fecha(fecha),
    ADD FOREIGN KEY (id_servicio) REFERENCES olap.dim_servicio(id_servicio),
    ADD FOREIGN KEY (codigo_prestacion) REFERENCES olap.dim_prestacion_odontologica(codigo_prestacion),
    ADD FOREIGN KEY (id_rango_etario) REFERENCES olap.dim_rango_etario(id_rango_etario),
    ADD FOREIGN KEY (id_sexo) REFERENCES olap.dim_sexo(id_sexo);

ALTER TABLE olap.fact_practica_enfermeria
    ADD PRIMARY KEY (id_practica_enfermeria),
    ADD FOREIGN KEY (id_saps) REFERENCES olap.dim_saps(id_saps),
    ADD FOREIGN KEY (fecha) REFERENCES olap.dim_fecha(fecha),
    ADD FOREIGN KEY (id_servicio) REFERENCES olap.dim_servicio(id_servicio),
    ADD FOREIGN KEY (id_prestacion_enfermeria) REFERENCES olap.dim_prestacion_enfermeria(id_prestacion_enfermeria);

-- ---------------------------------------------------------
-- BLOQUE 6: Validación de integridad (OLTP vs OLAP)
-- ---------------------------------------------------------

SELECT 'consulta_patologia' AS tabla,
       (SELECT SUM(cantidad) FROM oltp.consulta_patologia) AS total_oltp,
       (SELECT SUM(cantidad) FROM olap.fact_consulta_patologia) AS total_olap
UNION ALL
SELECT 'inmunizacion',
       (SELECT SUM(cantidad) FROM oltp.inmunizacion),
       (SELECT SUM(cantidad) FROM olap.fact_inmunizacion)
UNION ALL
SELECT 'consulta_medica',
       (SELECT SUM(cantidad) FROM oltp.consulta_medica),
       (SELECT SUM(cantidad) FROM olap.fact_consulta_medica)
UNION ALL
SELECT 'consulta_odontologica',
       (SELECT SUM(cantidad) FROM oltp.consulta_odontologica),
       (SELECT SUM(cantidad) FROM olap.fact_consulta_odontologica)
UNION ALL
SELECT 'practica_enfermeria',
       (SELECT SUM(cantidad) FROM oltp.practica_enfermeria),
       (SELECT SUM(cantidad) FROM olap.fact_practica_enfermeria);