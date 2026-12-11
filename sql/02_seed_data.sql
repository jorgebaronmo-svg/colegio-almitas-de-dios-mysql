-- =============================================================================
-- Sistema de Gestión Académica - Colegio Almitas de Dios
-- Archivo: sql/02_seed_data.sql
-- Descripción: Carga inicial idempotente de datos institucionales realistas y
--              generación masiva (>= 500 registros en matrículas y calificaciones)
--              mediante un procedimiento almacenado temporal.
-- Compatibilidad: MySQL 8.0.46+ en Windows 11 / MySQL Workbench
-- =============================================================================

USE colegio_almitas_de_dios;

SET NAMES utf8mb4;

-- =============================================================================
-- 1. Sedes de la institución
-- =============================================================================
INSERT INTO sedes_institucion
    (id, codigo_sede, nombre, direccion, ciudad, telefono, correo_contacto, activa)
VALUES
    (1, 'SEDE-PRIN', 'Sede Principal - Almitas de Dios', 'Calle 45 # 18-32, Barrio Teusaquillo', 'Bogotá D.C.', '601-3458910', 'secretaria.principal@almitasdedios.edu.co', 1),
    (2, 'SEDE-NORT', 'Sede Norte - Campestre',           'Carrera 15 # 134-50, Usaquén',         'Bogotá D.C.', '601-6124400', 'secretaria.norte@almitasdedios.edu.co',     1)
ON DUPLICATE KEY UPDATE
    nombre          = VALUES(nombre),
    direccion       = VALUES(direccion),
    telefono        = VALUES(telefono),
    correo_contacto = VALUES(correo_contacto),
    activa          = VALUES(activa);

-- =============================================================================
-- 2. Niveles y grados académicos (Primaria 1° a 5° y Bachillerato 6° a 11°)
-- =============================================================================
INSERT INTO niveles_grados
    (id, codigo_grado, nivel, nombre_grado, orden_grado, cupo_maximo, jornada)
VALUES
    (1,  'PRI-01', 'Primaria',     'Primero',   1,  30, 'Mañana'),
    (2,  'PRI-02', 'Primaria',     'Segundo',   2,  30, 'Mañana'),
    (3,  'PRI-03', 'Primaria',     'Tercero',   3,  32, 'Mañana'),
    (4,  'PRI-04', 'Primaria',     'Cuarto',    4,  32, 'Mañana'),
    (5,  'PRI-05', 'Primaria',     'Quinto',    5,  32, 'Mañana'),
    (6,  'BAC-06', 'Bachillerato', 'Sexto',     6,  35, 'Única'),
    (7,  'BAC-07', 'Bachillerato', 'Séptimo',   7,  35, 'Única'),
    (8,  'BAC-08', 'Bachillerato', 'Octavo',    8,  35, 'Única'),
    (9,  'BAC-09', 'Bachillerato', 'Noveno',    9,  35, 'Única'),
    (10, 'BAC-10', 'Bachillerato', 'Décimo',    10, 35, 'Única'),
    (11, 'BAC-11', 'Bachillerato', 'Undécimo',  11, 35, 'Única')
ON DUPLICATE KEY UPDATE
    nivel        = VALUES(nivel),
    nombre_grado = VALUES(nombre_grado),
    orden_grado  = VALUES(orden_grado),
    cupo_maximo  = VALUES(cupo_maximo),
    jornada      = VALUES(jornada);

-- =============================================================================
-- 3. Asignaturas del plan de estudios
-- =============================================================================
INSERT INTO asignaturas
    (id, codigo_asignatura, nombre, area_academica, nivel_aplica, intensidad_horaria, activa)
VALUES
    (1, 'MAT-GEN', 'Matemáticas',                  'Matemáticas',              'Todos',        5, 1),
    (2, 'ESP-LEN', 'Lengua Castellana',            'Humanidades',              'Todos',        5, 1),
    (3, 'ING-EXT', 'Inglés',                       'Idiomas Extranjeros',      'Todos',        4, 1),
    (4, 'CIE-NAT', 'Ciencias Naturales',           'Ciencias Naturales',       'Primaria',     4, 1),
    (5, 'SOC-HIS', 'Ciencias Sociales',            'Ciencias Sociales',        'Todos',        3, 1),
    (6, 'BIO-GEN', 'Biología',                     'Ciencias Naturales',       'Bachillerato', 4, 1),
    (7, 'FIS-MEC', 'Física',                       'Ciencias Naturales',       'Bachillerato', 3, 1),
    (8, 'QUI-GEN', 'Química',                      'Ciencias Naturales',       'Bachillerato', 3, 1),
    (9, 'TEC-INF', 'Tecnología e Informática',     'Tecnología',               'Todos',        2, 1),
    (10,'ETI-VAL', 'Ética y Valores Cristianos',   'Formación Humana',         'Todos',        2, 1)
ON DUPLICATE KEY UPDATE
    nombre             = VALUES(nombre),
    area_academica     = VALUES(area_academica),
    nivel_aplica       = VALUES(nivel_aplica),
    intensidad_horaria = VALUES(intensidad_horaria),
    activa             = VALUES(activa);

-- =============================================================================
-- 4. Estudiantes iniciales reales de ejemplo (IDs 1 al 10)
-- =============================================================================
INSERT INTO estudiantes
    (id, tipo_documento, numero_documento, nombres, apellidos, fecha_nacimiento,
     genero, correo, telefono, direccion, acudiente_nombre, acudiente_telefono, estado, sede_id)
VALUES
    (1,  'TI', '1023456001', 'Sofía Valentina',   'Gómez Martínez',    '2015-03-14', 'F', 'sofia.gomez@almitasdedios.edu.co',     '3104567801', 'Cra 20 # 41-15', 'Carolina Martínez',  '3104567800', 'Activo', 1),
    (2,  'TI', '1023456002', 'Mateo Alejandro',   'Rodríguez Pérez',   '2014-07-22', 'M', 'mateo.rodriguez@almitasdedios.edu.co', '3112345602', 'Cll 52 # 14-20', 'Andrés Rodríguez',   '3112345600', 'Activo', 1),
    (3,  'TI', '1023456003', 'Isabella',          'López Vargas',      '2013-11-05', 'F', 'isabella.lopez@almitasdedios.edu.co',  '3129876503', 'Cll 48 # 22-10', 'Sandra Vargas',      '3129876500', 'Activo', 1),
    (4,  'TI', '1023456004', 'Santiago',          'Hernández Castro',  '2012-01-19', 'M', 'santiago.hernandez@almitasdedios.edu.co','3157654304','Cra 18 # 60-12','Luis Hernández',     '3157654300', 'Activo', 1),
    (5,  'TI', '1023456005', 'Mariana',           'Torres Silva',      '2011-05-30', 'F', 'mariana.torres@almitasdedios.edu.co',  '3163456705', 'Cll 130 # 12-40','Patricia Silva',     '3163456700', 'Activo', 2),
    (6,  'TI', '1023456006', 'Juan José',         'Ramírez Morales',   '2010-09-12', 'M', 'juan.ramirez@almitasdedios.edu.co',    '3178901206', 'Cra 13 # 128-25','Jorge Ramírez',      '3178901200', 'Activo', 2),
    (7,  'TI', '1023456007', 'Valeria',           'Díaz Mendoza',      '2009-12-03', 'F', 'valeria.diaz@almitasdedios.edu.co',    '3185678907', 'Cll 53 # 19-08', 'Mónica Mendoza',     '3185678900', 'Activo', 1),
    (8,  'TI', '1023456008', 'Sebastián',         'Moreno Ortiz',      '2009-04-27', 'M', 'sebastian.moreno@almitasdedios.edu.co','3196789008', 'Cra 24 # 44-33', 'Claudia Ortiz',      '3196789000', 'Activo', 1),
    (9,  'CC', '1023456009', 'Camila Andrea',     'Ruiz Navarro',      '2008-08-17', 'F', 'camila.ruiz@almitasdedios.edu.co',     '3201234509', 'Cll 140 # 16-05','Fernando Ruiz',      '3201234500', 'Activo', 2),
    (10, 'TI', '1023456010', 'Emiliano',          'Castro Peña',       '2016-02-09', 'M', 'emiliano.castro@almitasdedios.edu.co', '3212345610', 'Cll 43 # 16-41', 'Diana Peña',         '3212345600', 'Activo', 1)
ON DUPLICATE KEY UPDATE
    nombres            = VALUES(nombres),
    apellidos          = VALUES(apellidos),
    estado             = VALUES(estado),
    sede_id            = VALUES(sede_id);

-- =============================================================================
-- 5. Matrículas iniciales de ejemplo (IDs 1 al 10)
-- =============================================================================
INSERT INTO matriculas
    (id, codigo_matricula, estudiante_id, grado_id, sede_id, anio_lectivo, fecha_matricula, estado, observaciones)
VALUES
    (1,  'MAT-2026-0001', 1,  5,  1, 2026, '2026-01-19', 'Activa', 'Matrícula ordinaria renovada'),
    (2,  'MAT-2026-0002', 2,  6,  1, 2026, '2026-01-19', 'Activa', 'Ingreso a bachillerato'),
    (3,  'MAT-2026-0003', 3,  7,  1, 2026, '2026-01-20', 'Activa', 'Matrícula ordinaria'),
    (4,  'MAT-2026-0004', 4,  8,  1, 2026, '2026-01-20', 'Activa', 'Matrícula ordinaria'),
    (5,  'MAT-2026-0005', 5,  9,  2, 2026, '2026-01-21', 'Activa', 'Sede Norte'),
    (6,  'MAT-2026-0006', 6,  10, 2, 2026, '2026-01-21', 'Activa', 'Media vocacional'),
    (7,  'MAT-2026-0007', 7,  11, 1, 2026, '2026-01-22', 'Activa', 'Último año escolar'),
    (8,  'MAT-2026-0008', 8,  11, 1, 2026, '2026-01-22', 'Activa', 'Último año escolar'),
    (9,  'MAT-2026-0009', 9,  11, 2, 2026, '2026-01-23', 'Activa', 'Beca excelencia académica'),
    (10, 'MAT-2026-0010', 10, 4,  1, 2026, '2026-01-23', 'Activa', 'Matrícula ordinaria')
ON DUPLICATE KEY UPDATE
    grado_id = VALUES(grado_id),
    estado   = VALUES(estado);

-- =============================================================================
-- 6. Calificaciones iniciales de ejemplo
-- =============================================================================
INSERT INTO calificaciones
    (matricula_id, asignatura_id, periodo, nota_parcial_1, nota_parcial_2, nota_final, observacion)
VALUES
    (1, 1, 1, 4.50, 4.70, 4.60, 'Excelente desempeño en operaciones'),
    (1, 2, 1, 4.20, 4.40, 4.30, 'Buena comprensión lectora'),
    (1, 3, 1, 4.00, 4.20, 4.10, 'Participación activa en clase'),
    (2, 1, 1, 3.80, 4.00, 3.90, 'Progreso constante'),
    (2, 6, 1, 4.10, 4.30, 4.20, 'Destacado en laboratorio'),
    (3, 1, 1, 4.60, 4.80, 4.70, 'Sobresaliente'),
    (4, 2, 1, 3.50, 3.70, 3.60, 'Cumple con los logros'),
    (5, 3, 1, 4.80, 4.90, 4.85, 'Nivel B1 consolidado'),
    (6, 7, 1, 3.90, 4.10, 4.00, 'Buen análisis de cinemática'),
    (7, 8, 1, 4.40, 4.60, 4.50, 'Excelente en estequiometría'),
    (8, 1, 1, 3.20, 3.40, 3.30, 'Requiere refuerzo en cálculo'),
    (9, 1, 1, 4.90, 5.00, 4.95, 'Mejor promedio de grado'),
    (10,4, 1, 4.30, 4.50, 4.40, 'Muy curioso e investigativo')
ON DUPLICATE KEY UPDATE
    nota_parcial_1 = VALUES(nota_parcial_1),
    nota_parcial_2 = VALUES(nota_parcial_2),
    nota_final     = VALUES(nota_final),
    observacion    = VALUES(observacion);

-- =============================================================================
-- 7. Procedimiento almacenado temporal para generación masiva de pruebas
-- Genera >= 500 registros en `matriculas` y >= 1500 en `calificaciones`
-- para pruebas posteriores de índices, EXPLAIN y rendimiento.
-- =============================================================================
DROP PROCEDURE IF EXISTS sp_generar_datos_prueba;

DELIMITER $$

CREATE PROCEDURE sp_generar_datos_prueba(IN p_cantidad_matriculas INT)
BEGIN
    DECLARE v_i INT DEFAULT 1;
    DECLARE v_est_id BIGINT UNSIGNED;
    DECLARE v_mat_id BIGINT UNSIGNED;
    DECLARE v_grado_id INT UNSIGNED;
    DECLARE v_sede_id INT UNSIGNED;
    DECLARE v_anio SMALLINT UNSIGNED;
    DECLARE v_estado VARCHAR(20);
    DECLARE v_doc VARCHAR(25);
    DECLARE v_cod_mat VARCHAR(30);
    DECLARE v_n1 DECIMAL(4,2);
    DECLARE v_n2 DECIMAL(4,2);
    DECLARE v_nf DECIMAL(4,2);
    DECLARE v_asig INT DEFAULT 1;

    -- Desactivar autocommit temporalmente dentro de una transacción para acelerar la carga
    START TRANSACTION;

    WHILE v_i <= p_cantidad_matriculas DO
        SET v_doc     = CONCAT('9000', LPAD(v_i, 6, '0'));
        SET v_sede_id = IF(v_i % 3 = 0, 2, 1);
        SET v_grado_id = 1 + (v_i % 11);

        -- Distribuir años lectivos (2023-2026) y estados para hacer selectivas las consultas
        SET v_anio = CASE (v_i % 4)
            WHEN 0 THEN 2023
            WHEN 1 THEN 2024
            WHEN 2 THEN 2025
            ELSE 2026
        END;

        SET v_estado = CASE
            WHEN v_anio < 2026 AND (v_i % 10 = 0) THEN 'Cancelada'
            WHEN v_anio < 2026 THEN 'Finalizada'
            WHEN v_i % 25 = 0 THEN 'Pendiente'
            ELSE 'Activa'
        END;

        -- Insertar estudiante de prueba de forma idempotente
        INSERT INTO estudiantes
            (tipo_documento, numero_documento, nombres, apellidos, fecha_nacimiento,
             genero, correo, telefono, direccion, acudiente_nombre, acudiente_telefono, estado, sede_id)
        VALUES
            ('TI', v_doc,
             CONCAT('Estudiante', v_i),
             CONCAT('Prueba', LPAD(v_i, 4, '0')),
             DATE_SUB('2016-01-01', INTERVAL (v_i % 3650) DAY),
             IF(v_i % 2 = 0, 'F', 'M'),
             CONCAT('est.prueba', v_i, '@almitasdedios.edu.co'),
             CONCAT('300', LPAD(v_i, 7, '0')),
             CONCAT('Calle ', (10 + (v_i % 90)), ' # ', (10 + (v_i % 50)), '-', (10 + (v_i % 40))),
             CONCAT('Acudiente ', v_i),
             CONCAT('310', LPAD(v_i, 7, '0')),
             'Activo',
             v_sede_id)
        ON DUPLICATE KEY UPDATE
            sede_id = VALUES(sede_id);

        SELECT id INTO v_est_id
        FROM estudiantes
        WHERE tipo_documento = 'TI' AND numero_documento = v_doc
        LIMIT 1;

        SET v_cod_mat = CONCAT('MAT-TST-', v_anio, '-', LPAD(v_i, 5, '0'));

        INSERT INTO matriculas
            (codigo_matricula, estudiante_id, grado_id, sede_id, anio_lectivo, fecha_matricula, estado, observaciones)
        VALUES
            (v_cod_mat, v_est_id, v_grado_id, v_sede_id, v_anio,
             MAKEDATE(v_anio, 15 + (v_i % 20)), v_estado, 'Registro generado para pruebas de rendimiento')
        ON DUPLICATE KEY UPDATE
            grado_id = VALUES(grado_id),
            estado   = VALUES(estado);

        SELECT id INTO v_mat_id
        FROM matriculas
        WHERE codigo_matricula = v_cod_mat
        LIMIT 1;

        -- Insertar 3 calificaciones por cada matrícula (total >= 1500 filas en calificaciones)
        SET v_asig = 1;
        WHILE v_asig <= 3 DO
            -- Generar notas determinísticas pero variadas entre 2.20 y 5.00
            SET v_n1 = ROUND(2.20 + (((v_i * 17 + v_asig * 31) % 281) / 100.0), 2);
            SET v_n2 = ROUND(2.20 + (((v_i * 23 + v_asig * 19) % 281) / 100.0), 2);
            SET v_nf = ROUND((v_n1 + v_n2) / 2.0, 2);

            INSERT INTO calificaciones
                (matricula_id, asignatura_id, periodo, nota_parcial_1, nota_parcial_2, nota_final, observacion)
            VALUES
                (v_mat_id, v_asig, 1, v_n1, v_n2, v_nf, 'Calificación generada para pruebas')
            ON DUPLICATE KEY UPDATE
                nota_parcial_1 = VALUES(nota_parcial_1),
                nota_parcial_2 = VALUES(nota_parcial_2),
                nota_final     = VALUES(nota_final);

            SET v_asig = v_asig + 1;
        END WHILE;

        SET v_i = v_i + 1;
    END WHILE;

    COMMIT;
END$$

DELIMITER ;

-- Ejecutar generación de 550 matrículas y 1,650 calificaciones de prueba
CALL sp_generar_datos_prueba(550);

-- Eliminar el procedimiento almacenado temporal una vez cumplida la carga
DROP PROCEDURE IF EXISTS sp_generar_datos_prueba;

-- Verificar el conteo de registros cargados
SELECT
    (SELECT COUNT(*) FROM sedes_institucion) AS total_sedes,
    (SELECT COUNT(*) FROM niveles_grados)    AS total_grados,
    (SELECT COUNT(*) FROM asignaturas)       AS total_asignaturas,
    (SELECT COUNT(*) FROM estudiantes)       AS total_estudiantes,
    (SELECT COUNT(*) FROM matriculas)        AS total_matriculas,
    (SELECT COUNT(*) FROM calificaciones)    AS total_calificaciones;
