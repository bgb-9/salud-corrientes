CREATE SCHEMA IF NOT EXISTS oltp;
SET search_path TO oltp;

-- =========================================================
-- NIVEL 1: Catálogos independientes (sin FOREIGN KEY)
-- =========================================================

CREATE TABLE sexo (
    id_sexo INTEGER PRIMARY KEY,
    codigo VARCHAR(5) NOT NULL,
    descripcion VARCHAR(50) NOT NULL
);

CREATE TABLE rango_etario (
    id_rango_etario INTEGER PRIMARY KEY,
    descripcion VARCHAR(50) NOT NULL
);

CREATE TABLE saps (
    id_saps INTEGER PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    barrio VARCHAR(100),
    direccion VARCHAR(200),
    latitud NUMERIC(9,6),
    longitud NUMERIC(9,6),
    tiene_coordenadas BOOLEAN
);

CREATE TABLE grupo_patologia (
    id_grupo_patologia INTEGER PRIMARY KEY,
    nombre VARCHAR(200) NOT NULL
);

CREATE TABLE servicio (
    id_servicio INTEGER PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL
);

CREATE TABLE vacuna (
    id_vacuna INTEGER PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL
);

CREATE TABLE prestacion_enfermeria (
    id_prestacion_enfermeria INTEGER PRIMARY KEY,
    tipo VARCHAR(100) NOT NULL
);

CREATE TABLE prestacion_odontologica (
    codigo_prestacion VARCHAR(20) PRIMARY KEY,
    detalle VARCHAR(255) -- permite NULL por los 2 registros vacíos en el CSV
);

-- =========================================================
-- NIVEL 2: Catálogos dependientes y tabla puente N:N
-- =========================================================

CREATE TABLE patologia (
    codigo_cie10 VARCHAR(10) PRIMARY KEY,
    descripcion VARCHAR(255) NOT NULL,
    id_grupo_patologia INTEGER REFERENCES grupo_patologia(id_grupo_patologia) -- permite NULL por las 8 filas sin grupo
);

CREATE TABLE saps_servicio (
    id_saps INTEGER NOT NULL REFERENCES saps(id_saps),
    id_servicio INTEGER NOT NULL REFERENCES servicio(id_servicio),
    PRIMARY KEY (id_saps, id_servicio)
);

-- =========================================================
-- NIVEL 3: Tablas de hechos (registros de actividad)
-- =========================================================

CREATE TABLE consulta_patologia (
    id_consulta_patologia INTEGER PRIMARY KEY,
    id_saps INTEGER NOT NULL REFERENCES saps(id_saps),
    fecha DATE NOT NULL,
    codigo_cie10 VARCHAR(10) NOT NULL REFERENCES patologia(codigo_cie10),
    id_rango_etario INTEGER NOT NULL REFERENCES rango_etario(id_rango_etario),
    id_sexo INTEGER NOT NULL REFERENCES sexo(id_sexo),
    cantidad INTEGER NOT NULL
);

CREATE TABLE inmunizacion (
    id_inmunizacion INTEGER PRIMARY KEY,
    id_saps INTEGER NOT NULL REFERENCES saps(id_saps),
    fecha DATE NOT NULL,
    id_vacuna INTEGER NOT NULL REFERENCES vacuna(id_vacuna),
    cantidad INTEGER NOT NULL
);

CREATE TABLE consulta_medica (
    id_consulta_medica INTEGER PRIMARY KEY,
    id_saps INTEGER NOT NULL REFERENCES saps(id_saps),
    fecha DATE NOT NULL,
    id_servicio INTEGER NOT NULL REFERENCES servicio(id_servicio),
    id_rango_etario INTEGER NOT NULL REFERENCES rango_etario(id_rango_etario),
    id_sexo INTEGER NOT NULL REFERENCES sexo(id_sexo),
    cantidad INTEGER NOT NULL
);

CREATE TABLE consulta_odontologica (
    id_consulta_odontologica INTEGER PRIMARY KEY,
    id_saps INTEGER NOT NULL REFERENCES saps(id_saps),
    fecha DATE NOT NULL,
    id_servicio INTEGER NOT NULL REFERENCES servicio(id_servicio),
    turno VARCHAR(20) NOT NULL,
    codigo_prestacion VARCHAR(20) NOT NULL REFERENCES prestacion_odontologica(codigo_prestacion),
    id_rango_etario INTEGER NOT NULL REFERENCES rango_etario(id_rango_etario),
    id_sexo INTEGER NOT NULL REFERENCES sexo(id_sexo),
    cantidad INTEGER NOT NULL
);

CREATE TABLE practica_enfermeria (
    id_practica_enfermeria INTEGER PRIMARY KEY,
    id_saps INTEGER NOT NULL REFERENCES saps(id_saps),
    fecha DATE NOT NULL,
    id_servicio INTEGER NOT NULL REFERENCES servicio(id_servicio),
    id_prestacion_enfermeria INTEGER NOT NULL REFERENCES prestacion_enfermeria(id_prestacion_enfermeria),
    cantidad INTEGER NOT NULL
);