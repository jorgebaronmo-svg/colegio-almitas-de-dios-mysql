-- =============================================================================
-- Sistema de Gestión Académica - Colegio Almitas de Dios
-- Archivo: sql/01_schema.sql
-- Descripción: Creación idempotente de la base de datos y su esquema relacional.
-- Compatibilidad: MySQL 8.0.46+ en Windows 11 / MySQL Workbench
-- =============================================================================

-- 1. Creación de la base de datos con soporte completo Unicode (utf8mb4)
CREATE DATABASE IF NOT EXISTS colegio_almitas_de_dios
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE colegio_almitas_de_dios;

-- Garantizar modo estricto en la sesión para validar integridad desde la creación
SET SESSION sql_mode = 'STRICT_TRANS_TABLES,NO_ENGINE_SUBSTITUTION';

-- =============================================================================
-- 2. Tabla: sedes_institucion
-- Almacena las sedes físicas del Colegio Almitas de Dios.
-- =============================================================================
CREATE TABLE IF NOT EXISTS sedes_institucion (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    codigo_sede     VARCHAR(20)  NOT NULL,
    nombre          VARCHAR(120) NOT NULL,
    direccion       VARCHAR(200) NOT NULL,
    ciudad          VARCHAR(80)  NOT NULL DEFAULT 'Bogotá D.C.',
    telefono        VARCHAR(30)  NOT NULL,
    correo_contacto VARCHAR(120) NOT NULL,
    activa          TINYINT(1)   NOT NULL DEFAULT 1,
    fecha_creacion  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_sedes_institucion PRIMARY KEY (id),
    CONSTRAINT uq_sedes_codigo      UNIQUE (codigo_sede),
    CONSTRAINT uq_sedes_nombre      UNIQUE (nombre),
    CONSTRAINT chk_sedes_activa     CHECK (activa IN (0, 1))
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci
  COMMENT='Sedes físicas de la institución educativa';

-- =============================================================================
-- 3. Tabla: niveles_grados
-- Catálogo de grados académicos para Primaria y Bachillerato.
-- =============================================================================
CREATE TABLE IF NOT EXISTS niveles_grados (
    id              INT UNSIGNED NOT NULL AUTO_INCREMENT,
    codigo_grado    VARCHAR(20)  NOT NULL,
    nivel           VARCHAR(30)  NOT NULL,
    nombre_grado    VARCHAR(60)  NOT NULL,
    orden_grado     TINYINT UNSIGNED NOT NULL,
    cupo_maximo     SMALLINT UNSIGNED NOT NULL DEFAULT 35,
    jornada         VARCHAR(20)  NOT NULL DEFAULT 'Mañana',
    CONSTRAINT pk_niveles_grados    PRIMARY KEY (id),
    CONSTRAINT uq_grados_codigo     UNIQUE (codigo_grado),
    CONSTRAINT uq_grados_nombre_jor UNIQUE (nombre_grado, jornada),
    CONSTRAINT chk_grados_nivel     CHECK (nivel IN ('Preescolar', 'Primaria', 'Bachillerato')),
    CONSTRAINT chk_grados_orden     CHECK (orden_grado BETWEEN 0 AND 11),
    CONSTRAINT chk_grados_cupo      CHECK (cupo_maximo BETWEEN 5 AND 60),
    CONSTRAINT chk_grados_jornada   CHECK (jornada IN ('Mañana', 'Tarde', 'Única'))
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci
  COMMENT='Niveles y grados académicos ofrecidos por el colegio';

-- =============================================================================
-- 4. Tabla: estudiantes
-- Registro maestro de estudiantes matriculados o históricos.
-- =============================================================================
CREATE TABLE IF NOT EXISTS estudiantes (
    id                  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    tipo_documento      VARCHAR(10)  NOT NULL DEFAULT 'TI',
    numero_documento    VARCHAR(25)  NOT NULL,
    nombres             VARCHAR(80)  NOT NULL,
    apellidos           VARCHAR(80)  NOT NULL,
    fecha_nacimiento    DATE         NOT NULL,
    genero              CHAR(1)      NOT NULL,
    correo              VARCHAR(120) NULL,
    telefono            VARCHAR(30)  NULL,
    direccion           VARCHAR(200) NOT NULL,
    acudiente_nombre    VARCHAR(120) NOT NULL,
    acudiente_telefono  VARCHAR(30)  NOT NULL,
    estado              VARCHAR(20)  NOT NULL DEFAULT 'Activo',
    sede_id             INT UNSIGNED NOT NULL,
    fecha_registro      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT pk_estudiantes         PRIMARY KEY (id),
    CONSTRAINT uq_estudiantes_doc     UNIQUE (tipo_documento, numero_documento),
    CONSTRAINT fk_estudiantes_sede    FOREIGN KEY (sede_id)
        REFERENCES sedes_institucion (id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_est_tipo_doc       CHECK (tipo_documento IN ('RC', 'TI', 'CC', 'CE', 'PPT')),
    CONSTRAINT chk_est_genero         CHECK (genero IN ('M', 'F', 'O')),
    CONSTRAINT chk_est_estado         CHECK (estado IN ('Activo', 'Inactivo', 'Retirado', 'Egresado'))
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci
  COMMENT='Información personal y de contacto de los estudiantes';

-- =============================================================================
-- 5. Tabla: asignaturas
-- Catálogo de materias del plan de estudios institucional.
-- =============================================================================
CREATE TABLE IF NOT EXISTS asignaturas (
    id                  INT UNSIGNED NOT NULL AUTO_INCREMENT,
    codigo_asignatura   VARCHAR(20)  NOT NULL,
    nombre              VARCHAR(100) NOT NULL,
    area_academica      VARCHAR(80)  NOT NULL,
    nivel_aplica        VARCHAR(30)  NOT NULL DEFAULT 'Todos',
    intensidad_horaria  TINYINT UNSIGNED NOT NULL DEFAULT 4,
    activa              TINYINT(1)   NOT NULL DEFAULT 1,
    CONSTRAINT pk_asignaturas        PRIMARY KEY (id),
    CONSTRAINT uq_asignaturas_codigo UNIQUE (codigo_asignatura),
    CONSTRAINT uq_asignaturas_nombre UNIQUE (nombre, nivel_aplica),
    CONSTRAINT chk_asig_nivel        CHECK (nivel_aplica IN ('Preescolar', 'Primaria', 'Bachillerato', 'Todos')),
    CONSTRAINT chk_asig_intensidad   CHECK (intensidad_horaria BETWEEN 1 AND 20),
    CONSTRAINT chk_asig_activa       CHECK (activa IN (0, 1))
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci
  COMMENT='Asignaturas del plan curricular del colegio';

-- =============================================================================
-- 6. Tabla: matriculas
-- Vincula a un estudiante con un grado, sede y año lectivo específico.
-- Nota de diseño: El índice único comienza por estudiante_id para permitir
-- demostrar posteriormente la optimización por (anio_lectivo, estado).
-- =============================================================================
CREATE TABLE IF NOT EXISTS matriculas (
    id                  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    codigo_matricula    VARCHAR(30)  NOT NULL,
    estudiante_id       BIGINT UNSIGNED NOT NULL,
    grado_id            INT UNSIGNED NOT NULL,
    sede_id             INT UNSIGNED NOT NULL,
    anio_lectivo        SMALLINT UNSIGNED NOT NULL,
    fecha_matricula     DATE         NOT NULL,
    estado              VARCHAR(20)  NOT NULL DEFAULT 'Activa',
    observaciones       VARCHAR(255) NULL,
    fecha_creacion      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_matriculas          PRIMARY KEY (id),
    CONSTRAINT uq_matriculas_codigo   UNIQUE (codigo_matricula),
    CONSTRAINT uq_matricula_est_anio  UNIQUE (estudiante_id, anio_lectivo),
    CONSTRAINT fk_matriculas_est      FOREIGN KEY (estudiante_id)
        REFERENCES estudiantes (id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_matriculas_grado    FOREIGN KEY (grado_id)
        REFERENCES niveles_grados (id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_matriculas_sede     FOREIGN KEY (sede_id)
        REFERENCES sedes_institucion (id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_mat_anio           CHECK (anio_lectivo BETWEEN 2015 AND 2100),
    CONSTRAINT chk_mat_estado         CHECK (estado IN ('Activa', 'Pendiente', 'Cancelada', 'Finalizada'))
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci
  COMMENT='Registro de matrículas académicas por estudiante y año lectivo';

-- =============================================================================
-- 7. Tabla: calificaciones
-- Registra las notas por período académico (escala institucional 0.00 a 5.00).
-- =============================================================================
CREATE TABLE IF NOT EXISTS calificaciones (
    id                  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    matricula_id        BIGINT UNSIGNED NOT NULL,
    asignatura_id       INT UNSIGNED NOT NULL,
    periodo             TINYINT UNSIGNED NOT NULL,
    nota_parcial_1      DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    nota_parcial_2      DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    nota_final          DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    observacion         VARCHAR(255) NULL,
    fecha_registro      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT pk_calificaciones      PRIMARY KEY (id),
    CONSTRAINT uq_calif_mat_asig_per  UNIQUE (matricula_id, asignatura_id, periodo),
    CONSTRAINT fk_calif_matricula     FOREIGN KEY (matricula_id)
        REFERENCES matriculas (id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_calif_asignatura    FOREIGN KEY (asignatura_id)
        REFERENCES asignaturas (id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_calif_periodo      CHECK (periodo BETWEEN 1 AND 4),
    CONSTRAINT chk_calif_p1           CHECK (nota_parcial_1 BETWEEN 0.00 AND 5.00),
    CONSTRAINT chk_calif_p2           CHECK (nota_parcial_2 BETWEEN 0.00 AND 5.00),
    CONSTRAINT chk_calif_final        CHECK (nota_final BETWEEN 0.00 AND 5.00)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci
  COMMENT='Calificaciones académicas por matrícula, asignatura y período';

-- =============================================================================
-- 8. Tabla: auditoria_calificaciones
-- Bitácora inmutable alimentada por triggers sobre la tabla calificaciones.
-- No se define FK estricta hacia calificaciones para conservar el rastro tras DELETE.
-- =============================================================================
CREATE TABLE IF NOT EXISTS auditoria_calificaciones (
    id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    calificacion_id BIGINT UNSIGNED NOT NULL,
    matricula_id    BIGINT UNSIGNED NOT NULL,
    asignatura_id   INT UNSIGNED NOT NULL,
    periodo         TINYINT UNSIGNED NOT NULL,
    usuario_bd      VARCHAR(100) NOT NULL,
    accion          VARCHAR(10)  NOT NULL,
    valor_anterior  JSON         NULL,
    valor_nuevo     JSON         NULL,
    fecha_hora      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_auditoria_calif     PRIMARY KEY (id),
    CONSTRAINT chk_aud_accion         CHECK (accion IN ('INSERT', 'UPDATE', 'DELETE'))
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci
  COMMENT='Auditoría automática de cambios sobre la tabla calificaciones';

-- Verificación rápida de las tablas creadas
SHOW TABLES FROM colegio_almitas_de_dios;
