-- =============================================================================
-- Sistema de Gestión Académica - Colegio Almitas de Dios
-- Archivo: sql/06_physical_resources.sql
-- Descripción: Diagnóstico de recursos físicos y lógicos en MySQL 8.0:
--              motor InnoDB, tablespaces, archivos físicos (.ibd), datadir,
--              uso del InnoDB Buffer Pool en RAM y resumen de tipos de datos.
-- Nota: Ejecutar en MySQL Workbench conectado como usuario administrador
--       (`root` o cuenta con privilegio PROCESS) para ver FILES/INNODB_TABLESPACES.
-- Compatibilidad: MySQL 8.0.46+ en Windows 11 / MySQL Workbench
-- =============================================================================

USE colegio_almitas_de_dios;

-- =============================================================================
-- 1. Motor de almacenamiento InnoDB y tamaño lógico de tablas (datos + índices)
-- =============================================================================
SELECT
    TABLE_NAME                                            AS tabla,
    ENGINE                                                AS motor,
    ROW_FORMAT                                            AS formato_fila,
    TABLE_ROWS                                            AS filas_estimadas,
    ROUND(DATA_LENGTH / 1024 / 1024, 4)                   AS datos_mb,
    ROUND(INDEX_LENGTH / 1024 / 1024, 4)                  AS indices_mb,
    ROUND((DATA_LENGTH + INDEX_LENGTH) / 1024 / 1024, 4)  AS total_logico_mb,
    ROUND(DATA_FREE / 1024 / 1024, 4)                     AS libre_asignado_mb,
    TABLE_COLLATION                                       AS colacion
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'colegio_almitas_de_dios'
ORDER BY (DATA_LENGTH + INDEX_LENGTH) DESC;

-- =============================================================================
-- 2. Configuración física del servidor: carpeta de datos y file-per-table
-- innodb_file_per_table = 1 indica que cada tabla tiene su propio archivo .ibd.
-- =============================================================================
SELECT
    @@version               AS version_mysql,
    @@datadir               AS directorio_fisico_datos,
    @@innodb_file_per_table AS file_per_table_activo,
    @@innodb_data_file_path AS tablespace_sistema,
    @@innodb_page_size      AS tamanio_pagina_bytes;

-- =============================================================================
-- 3. Archivos físicos (.ibd) y tablespaces del esquema académico
-- Combina INFORMATION_SCHEMA.FILES (ruta del archivo) con
-- INFORMATION_SCHEMA.INNODB_TABLESPACES (tamaño real asignado en disco).
-- =============================================================================
SELECT
    f.FILE_ID                                             AS space_id,
    f.TABLESPACE_NAME                                     AS tablespace,
    f.FILE_NAME                                           AS archivo_fisico_ibd,
    f.FILE_TYPE                                           AS tipo_archivo,
    f.ENGINE                                              AS motor,
    t.SPACE_TYPE                                          AS tipo_tablespace,
    t.ROW_FORMAT                                          AS formato_fila,
    t.PAGE_SIZE                                           AS pagina_bytes,
    ROUND(t.FILE_SIZE / 1024, 2)                          AS tamanio_aparente_kb,
    ROUND(t.ALLOCATED_SIZE / 1024, 2)                     AS asignado_disco_kb,
    ROUND(t.ALLOCATED_SIZE / 1024 / 1024, 4)              AS asignado_disco_mb,
    f.STATUS                                              AS estado_archivo,
    t.STATE                                               AS estado_tablespace
FROM INFORMATION_SCHEMA.FILES AS f
LEFT JOIN INFORMATION_SCHEMA.INNODB_TABLESPACES AS t
    ON t.SPACE = f.FILE_ID
WHERE f.TABLESPACE_NAME LIKE 'colegio_almitas_de_dios/%'
   OR f.TABLESPACE_NAME LIKE 'innodb_%'
ORDER BY f.TABLESPACE_NAME;

-- =============================================================================
-- 4. Memoria del servidor asignada al Buffer Pool y buffers de InnoDB
-- En entornos locales Windows suele iniciar en 128 MB por defecto;
-- en servidores dedicados a BD se recomienda asignar entre 50% y 70% de la RAM.
-- =============================================================================
SELECT
    VARIABLE_NAME                                            AS parametro_memoria,
    VARIABLE_VALUE                                           AS valor_bytes,
    ROUND(CAST(VARIABLE_VALUE AS UNSIGNED) / 1024 / 1024, 2) AS valor_mb
FROM performance_schema.global_variables
WHERE VARIABLE_NAME IN (
    'innodb_buffer_pool_size',
    'innodb_buffer_pool_chunk_size',
    'innodb_log_buffer_size'
)
ORDER BY VARIABLE_NAME;

SHOW VARIABLES WHERE Variable_name IN (
    'innodb_buffer_pool_size',
    'innodb_buffer_pool_instances',
    'innodb_buffer_pool_chunk_size',
    'innodb_log_buffer_size'
);

-- Estado actual de páginas del Buffer Pool en memoria RAM
SHOW GLOBAL STATUS LIKE 'Innodb_buffer_pool_pages_%';

-- Porcentaje de ocupación del Buffer Pool en este momento
SELECT
    MAX(CASE WHEN VARIABLE_NAME = 'Innodb_buffer_pool_pages_total' THEN CAST(VARIABLE_VALUE AS UNSIGNED) END) AS paginas_totales,
    MAX(CASE WHEN VARIABLE_NAME = 'Innodb_buffer_pool_pages_data'  THEN CAST(VARIABLE_VALUE AS UNSIGNED) END) AS paginas_con_datos,
    MAX(CASE WHEN VARIABLE_NAME = 'Innodb_buffer_pool_pages_free'  THEN CAST(VARIABLE_VALUE AS UNSIGNED) END) AS paginas_libres,
    ROUND(
        100.0 *
        MAX(CASE WHEN VARIABLE_NAME = 'Innodb_buffer_pool_pages_data' THEN CAST(VARIABLE_VALUE AS UNSIGNED) END) /
        NULLIF(MAX(CASE WHEN VARIABLE_NAME = 'Innodb_buffer_pool_pages_total' THEN CAST(VARIABLE_VALUE AS UNSIGNED) END), 0),
        2
    ) AS porcentaje_uso_buffer_pool
FROM performance_schema.global_status
WHERE VARIABLE_NAME IN (
    'Innodb_buffer_pool_pages_total',
    'Innodb_buffer_pool_pages_data',
    'Innodb_buffer_pool_pages_free'
);

-- =============================================================================
-- 5. Resumen de tipos de datos utilizados (gestión lógica y ahorro de espacio)
-- =============================================================================
SET SESSION group_concat_max_len = 4096;

SELECT
    TABLE_NAME                                            AS tabla,
    COUNT(*)                                              AS total_columnas,
    GROUP_CONCAT(
        CONCAT(COLUMN_NAME, ':', COLUMN_TYPE)
        ORDER BY ORDINAL_POSITION
        SEPARATOR ', '
    )                                                     AS tipos_de_datos
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'colegio_almitas_de_dios'
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;
