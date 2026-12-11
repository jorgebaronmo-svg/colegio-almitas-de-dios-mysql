-- =============================================================================
-- Sistema de Gestión Académica - Colegio Almitas de Dios
-- Archivo: sql/05_indexes_explain.sql
-- Descripción: Diagnóstico de almacenamiento e innodb_buffer_pool_size, y
--              demostración práctica de optimización con índices compuestos y
--              planes de ejecución EXPLAIN (antes vs. después).
-- Compatibilidad: MySQL 8.0.46+ en Windows 11 / MySQL Workbench
-- =============================================================================

USE colegio_almitas_de_dios;

-- =============================================================================
-- 1. Diagnóstico de almacenamiento por tabla (Datos e Índices en MB)
-- =============================================================================
SELECT
    TABLE_NAME                                                       AS tabla,
    ENGINE                                                           AS motor,
    TABLE_ROWS                                                       AS filas_estimadas,
    ROUND(DATA_LENGTH / 1024 / 1024, 4)                              AS datos_mb,
    ROUND(INDEX_LENGTH / 1024 / 1024, 4)                             AS indices_mb,
    ROUND((DATA_LENGTH + INDEX_LENGTH) / 1024 / 1024, 4)             AS total_mb,
    TABLE_COLLATION                                                  AS colacion
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'colegio_almitas_de_dios'
ORDER BY (DATA_LENGTH + INDEX_LENGTH) DESC;

-- =============================================================================
-- 2. Diagnóstico de memoria asignada a InnoDB Buffer Pool
-- =============================================================================
SHOW VARIABLES LIKE 'innodb_buffer_pool%';

SELECT
    VARIABLE_NAME                                                    AS variable_memoria,
    VARIABLE_VALUE                                                   AS valor_bytes,
    ROUND(CAST(VARIABLE_VALUE AS UNSIGNED) / 1024 / 1024, 2)         AS valor_mb
FROM performance_schema.global_variables
WHERE VARIABLE_NAME IN ('innodb_buffer_pool_size', 'innodb_buffer_pool_chunk_size');

-- =============================================================================
-- 3. Utilidad temporal para manipular índices de forma idempotente en MySQL 8.0
-- (MySQL 8.0 no soporta CREATE INDEX IF NOT EXISTS / DROP INDEX IF EXISTS)
-- =============================================================================
DROP PROCEDURE IF EXISTS sp_gestionar_indice_demo;

DELIMITER $$

CREATE PROCEDURE sp_gestionar_indice_demo(
    IN p_accion VARCHAR(10),
    IN p_tabla  VARCHAR(64),
    IN p_indice VARCHAR(64),
    IN p_cols   VARCHAR(255)
)
BEGIN
    DECLARE v_existe INT DEFAULT 0;

    SELECT COUNT(*) INTO v_existe
    FROM INFORMATION_SCHEMA.STATISTICS
    WHERE TABLE_SCHEMA = 'colegio_almitas_de_dios'
      AND TABLE_NAME   = p_tabla
      AND INDEX_NAME   = p_indice;

    IF p_accion = 'DROP' AND v_existe > 0 THEN
        SET @sql_stmt = CONCAT('DROP INDEX ', p_indice, ' ON ', p_tabla);
        PREPARE stmt FROM @sql_stmt;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    ELSEIF p_accion = 'CREATE' AND v_existe = 0 THEN
        SET @sql_stmt = CONCAT('CREATE INDEX ', p_indice, ' ON ', p_tabla, ' (', p_cols, ')');
        PREPARE stmt FROM @sql_stmt;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    END IF;
END$$

DELIMITER ;

-- =============================================================================
-- 4. FASE A: Línea base SIN índices compuestos (EXPLAIN previo)
-- Aseguramos que los índices compuestos de prueba no existan antes de medir.
-- =============================================================================
CALL sp_gestionar_indice_demo('DROP', 'matriculas',     'idx_matriculas_anio_estado',       '');
CALL sp_gestionar_indice_demo('DROP', 'calificaciones', 'idx_calificaciones_nota_matricula','');

ANALYZE TABLE matriculas, calificaciones;

-- Consulta compleja de reporte académico filtrando por anio_lectivo, estado y
-- rango de nota_final (cuadro de honor / desempeño sobresaliente).
EXPLAIN
SELECT
    m.anio_lectivo,
    m.estado                            AS estado_matricula,
    g.nombre_grado,
    a.nombre                            AS asignatura,
    e.numero_documento,
    CONCAT(e.nombres, ' ', e.apellidos) AS estudiante,
    c.periodo,
    c.nota_final
FROM matriculas AS m
INNER JOIN calificaciones AS c
    ON c.matricula_id = m.id
INNER JOIN estudiantes AS e
    ON e.id = m.estudiante_id
INNER JOIN niveles_grados AS g
    ON g.id = m.grado_id
INNER JOIN asignaturas AS a
    ON a.id = c.asignatura_id
WHERE m.anio_lectivo = 2026
  AND m.estado = 'Activa'
  AND c.nota_final BETWEEN 4.50 AND 5.00
ORDER BY c.nota_final DESC, g.orden_grado ASC, e.apellidos ASC;

-- =============================================================================
-- 5. FASE B: Creación de índices compuestos optimizados
-- - idx_matriculas_anio_estado: filtra rápidamente por (anio_lectivo, estado)
--   y cubre grado_id/estudiante_id según el plan del optimizador.
-- - idx_calificaciones_nota_matricula: optimiza el filtro de rango sobre
--   nota_final junto con la clave de unión matricula_id y asignatura_id.
-- =============================================================================
CALL sp_gestionar_indice_demo(
    'CREATE',
    'matriculas',
    'idx_matriculas_anio_estado',
    'anio_lectivo, estado, grado_id, estudiante_id'
);

CALL sp_gestionar_indice_demo(
    'CREATE',
    'calificaciones',
    'idx_calificaciones_nota_matricula',
    'nota_final, matricula_id, asignatura_id, periodo'
);

ANALYZE TABLE matriculas, calificaciones;

-- =============================================================================
-- 6. FASE C: Misma consulta compleja CON índices compuestos (EXPLAIN posterior)
-- Compare las columnas `type`, `possible_keys`, `key`, `rows` y `Extra`
-- respecto al EXPLAIN de la Fase A.
-- =============================================================================
EXPLAIN
SELECT
    m.anio_lectivo,
    m.estado                            AS estado_matricula,
    g.nombre_grado,
    a.nombre                            AS asignatura,
    e.numero_documento,
    CONCAT(e.nombres, ' ', e.apellidos) AS estudiante,
    c.periodo,
    c.nota_final
FROM matriculas AS m
INNER JOIN calificaciones AS c
    ON c.matricula_id = m.id
INNER JOIN estudiantes AS e
    ON e.id = m.estudiante_id
INNER JOIN niveles_grados AS g
    ON g.id = m.grado_id
INNER JOIN asignaturas AS a
    ON a.id = c.asignatura_id
WHERE m.anio_lectivo = 2026
  AND m.estado = 'Activa'
  AND c.nota_final BETWEEN 4.50 AND 5.00
ORDER BY c.nota_final DESC, g.orden_grado ASC, e.apellidos ASC;

-- Ejecución real de la consulta para visualizar resultados del reporte
SELECT
    m.anio_lectivo,
    m.estado                            AS estado_matricula,
    g.nombre_grado,
    a.nombre                            AS asignatura,
    e.numero_documento,
    CONCAT(e.nombres, ' ', e.apellidos) AS estudiante,
    c.periodo,
    c.nota_final
FROM matriculas AS m
INNER JOIN calificaciones AS c
    ON c.matricula_id = m.id
INNER JOIN estudiantes AS e
    ON e.id = m.estudiante_id
INNER JOIN niveles_grados AS g
    ON g.id = m.grado_id
INNER JOIN asignaturas AS a
    ON a.id = c.asignatura_id
WHERE m.anio_lectivo = 2026
  AND m.estado = 'Activa'
  AND c.nota_final BETWEEN 4.50 AND 5.00
ORDER BY c.nota_final DESC, g.orden_grado ASC, e.apellidos ASC
LIMIT 25;

-- Limpieza del procedimiento auxiliar temporal
DROP PROCEDURE IF EXISTS sp_gestionar_indice_demo;
