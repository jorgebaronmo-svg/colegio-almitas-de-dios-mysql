-- =============================================================================
-- Sistema de Gestión Académica - Colegio Almitas de Dios
-- Archivo: sql/04_automation_events.sql
-- Descripción: Activación del Event Scheduler, creación de tabla de reportes
--              consolidados y definición idempotente de eventos programados
--              (resumen académico diario y depuración mensual de auditoría).
-- Compatibilidad: MySQL 8.0.46+ en Windows 11 / MySQL Workbench
-- =============================================================================

USE colegio_almitas_de_dios;

-- =============================================================================
-- 1. Activación del planificador de eventos de MySQL
-- Nota: Requiere privilegio SYSTEM_VARIABLES_ADMIN o SUPER (ej. usuario root).
-- Para persistencia tras reinicios en Windows, incluir event_scheduler=ON en my.ini.
-- =============================================================================
SET GLOBAL event_scheduler = ON;

-- =============================================================================
-- 2. Tabla de consolidación: reportes_resumen_academico
-- Almacena fotografías diarias del promedio de notas y total de matriculados
-- por año lectivo y grado académico.
-- =============================================================================
CREATE TABLE IF NOT EXISTS reportes_resumen_academico (
    id                  BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    fecha_corte         DATE NOT NULL,
    anio_lectivo        SMALLINT UNSIGNED NOT NULL,
    grado_id            INT UNSIGNED NOT NULL,
    total_matriculados  INT UNSIGNED NOT NULL DEFAULT 0,
    promedio_notas      DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    nota_minima         DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    nota_maxima         DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    fecha_generacion    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT pk_reportes_resumen         PRIMARY KEY (id),
    CONSTRAINT uq_resumen_corte_anio_grado UNIQUE (fecha_corte, anio_lectivo, grado_id),
    CONSTRAINT fk_resumen_grado            FOREIGN KEY (grado_id)
        REFERENCES niveles_grados (id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci
  COMMENT='Resumen académico diario por grado y año lectivo';

-- =============================================================================
-- 3. Evento 1: Resumen académico diario (evt_resumen_academico_diario)
-- Calcula el total de estudiantes con matrícula activa y el promedio de notas
-- por grado académico cada día, actualizando el corte de la fecha actual.
-- =============================================================================
DROP EVENT IF EXISTS evt_resumen_academico_diario;

DELIMITER $$

CREATE EVENT evt_resumen_academico_diario
    ON SCHEDULE EVERY 1 DAY
    STARTS (TIMESTAMP(CURRENT_DATE) + INTERVAL 1 DAY + INTERVAL 23 HOUR)
    ON COMPLETION PRESERVE
    ENABLE
    COMMENT 'Calcula diariamente el promedio de notas y total de matriculados por grado'
DO
BEGIN
    INSERT INTO reportes_resumen_academico (
        fecha_corte,
        anio_lectivo,
        grado_id,
        total_matriculados,
        promedio_notas,
        nota_minima,
        nota_maxima
    )
    SELECT
        CURDATE()                                      AS fecha_corte,
        m.anio_lectivo                                 AS anio_lectivo,
        g.id                                           AS grado_id,
        COUNT(DISTINCT m.id)                           AS total_matriculados,
        COALESCE(ROUND(AVG(c.nota_final), 2), 0.00)    AS promedio_notas,
        COALESCE(MIN(c.nota_final), 0.00)              AS nota_minima,
        COALESCE(MAX(c.nota_final), 0.00)              AS nota_maxima
    FROM matriculas AS m
    INNER JOIN niveles_grados AS g
        ON g.id = m.grado_id
    LEFT JOIN calificaciones AS c
        ON c.matricula_id = m.id
    WHERE m.estado = 'Activa'
    GROUP BY m.anio_lectivo, g.id
    ON DUPLICATE KEY UPDATE
        total_matriculados = VALUES(total_matriculados),
        promedio_notas     = VALUES(promedio_notas),
        nota_minima        = VALUES(nota_minima),
        nota_maxima        = VALUES(nota_maxima),
        fecha_generacion   = CURRENT_TIMESTAMP;
END$$

DELIMITER ;

-- =============================================================================
-- 4. Evento 2: Limpieza mensual de auditoría (evt_limpieza_auditoria_mensual)
-- Elimina registros en `auditoria_calificaciones` con más de 180 días de
-- antigüedad para controlar el crecimiento histórico de la tabla de bitácora.
-- =============================================================================
DROP EVENT IF EXISTS evt_limpieza_auditoria_mensual;

DELIMITER $$

CREATE EVENT evt_limpieza_auditoria_mensual
    ON SCHEDULE EVERY 1 MONTH
    STARTS (TIMESTAMP(CURRENT_DATE) + INTERVAL 1 DAY + INTERVAL 2 HOUR)
    ON COMPLETION PRESERVE
    ENABLE
    COMMENT 'Depura mensualmente registros de auditoría con más de 180 días'
DO
BEGIN
    DELETE FROM auditoria_calificaciones
    WHERE fecha_hora < DATE_SUB(NOW(), INTERVAL 180 DAY);
END$$

DELIMITER ;

-- =============================================================================
-- 5. Ejecución de prueba inmediata del resumen para verificar resultados
-- (Simula la primera corrida del evento diario en la fecha actual)
-- =============================================================================
INSERT INTO reportes_resumen_academico (
    fecha_corte,
    anio_lectivo,
    grado_id,
    total_matriculados,
    promedio_notas,
    nota_minima,
    nota_maxima
)
SELECT
    CURDATE(),
    m.anio_lectivo,
    g.id,
    COUNT(DISTINCT m.id),
    COALESCE(ROUND(AVG(c.nota_final), 2), 0.00),
    COALESCE(MIN(c.nota_final), 0.00),
    COALESCE(MAX(c.nota_final), 0.00)
FROM matriculas AS m
INNER JOIN niveles_grados AS g
    ON g.id = m.grado_id
LEFT JOIN calificaciones AS c
    ON c.matricula_id = m.id
WHERE m.estado = 'Activa'
GROUP BY m.anio_lectivo, g.id
ON DUPLICATE KEY UPDATE
    total_matriculados = VALUES(total_matriculados),
    promedio_notas     = VALUES(promedio_notas),
    nota_minima        = VALUES(nota_minima),
    nota_maxima        = VALUES(nota_maxima),
    fecha_generacion   = CURRENT_TIMESTAMP;

-- =============================================================================
-- 6. Verificación de estado del Event Scheduler y eventos creados
-- =============================================================================
SHOW VARIABLES LIKE 'event_scheduler';
SHOW EVENTS FROM colegio_almitas_de_dios;
SELECT * FROM reportes_resumen_academico ORDER BY anio_lectivo DESC, grado_id ASC;
