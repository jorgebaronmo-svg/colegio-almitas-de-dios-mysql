-- =============================================================================
-- Sistema de Gestión Académica - Colegio Almitas de Dios
-- Archivo: sql/03_security_audit.sql
-- Descripción: Implementación idempotente del modelo de seguridad basado en
--              roles (RBAC), usuarios locales, principio de mínimo privilegio,
--              demostración de REVOKE y triggers de auditoría en calificaciones.
-- Compatibilidad: MySQL 8.0.46+ en Windows 11 / MySQL Workbench
-- =============================================================================

USE colegio_almitas_de_dios;

-- =============================================================================
-- 1. Creación de roles institucionales
-- =============================================================================
CREATE ROLE IF NOT EXISTS
    'rol_docente',
    'rol_secretaria',
    'rol_consulta_rectoria';

-- =============================================================================
-- 2. Asignación de permisos mínimos (Principio de Mínimo Privilegio)
-- =============================================================================

-- Rol Docente: consulta catálogos, estudiantes y matrículas; registra/actualiza notas
-- (No puede eliminar calificaciones ni modificar datos personales de estudiantes)
GRANT SELECT ON colegio_almitas_de_dios.sedes_institucion TO 'rol_docente';
GRANT SELECT ON colegio_almitas_de_dios.niveles_grados    TO 'rol_docente';
GRANT SELECT ON colegio_almitas_de_dios.asignaturas       TO 'rol_docente';
GRANT SELECT ON colegio_almitas_de_dios.estudiantes       TO 'rol_docente';
GRANT SELECT ON colegio_almitas_de_dios.matriculas        TO 'rol_docente';
GRANT SELECT, INSERT, UPDATE ON colegio_almitas_de_dios.calificaciones TO 'rol_docente';

-- Rol Secretaría: gestiona estudiantes y matrículas; consulta catálogos y notas
GRANT SELECT ON colegio_almitas_de_dios.sedes_institucion TO 'rol_secretaria';
GRANT SELECT ON colegio_almitas_de_dios.niveles_grados    TO 'rol_secretaria';
GRANT SELECT ON colegio_almitas_de_dios.asignaturas       TO 'rol_secretaria';
GRANT SELECT ON colegio_almitas_de_dios.calificaciones    TO 'rol_secretaria';
GRANT SELECT, INSERT, UPDATE ON colegio_almitas_de_dios.estudiantes TO 'rol_secretaria';
GRANT SELECT, INSERT, UPDATE ON colegio_almitas_de_dios.matriculas  TO 'rol_secretaria';

-- Rol Consulta Rectoría: solo lectura sobre toda la base académica (incluyendo auditoría)
GRANT SELECT ON colegio_almitas_de_dios.* TO 'rol_consulta_rectoria';

-- =============================================================================
-- 3. Ejemplo práctico e idempotente de REVOKE
-- Se concede temporalmente un permiso excesivo (DELETE sobre calificaciones)
-- y se revoca inmediatamente para demostrar cómo retirar privilegios innecesarios.
-- =============================================================================
GRANT DELETE ON colegio_almitas_de_dios.calificaciones TO 'rol_docente';
REVOKE DELETE ON colegio_almitas_de_dios.calificaciones FROM 'rol_docente';

-- =============================================================================
-- 4. Creación de usuarios locales de aplicación y activación de roles por defecto
-- NOTA DE SEGURIDAD: Cambiar estas contraseñas en un entorno productivo real.
-- =============================================================================
CREATE USER IF NOT EXISTS 'docente_app'@'localhost'
    IDENTIFIED BY 'Docente#Almitas2026!';

CREATE USER IF NOT EXISTS 'secretaria_app'@'localhost'
    IDENTIFIED BY 'Secretaria#Almitas2026!';

CREATE USER IF NOT EXISTS 'rector_app'@'localhost'
    IDENTIFIED BY 'Rectoria#Almitas2026!';

-- Vincular cada usuario con su rol correspondiente
GRANT 'rol_docente'           TO 'docente_app'@'localhost';
GRANT 'rol_secretaria'        TO 'secretaria_app'@'localhost';
GRANT 'rol_consulta_rectoria' TO 'rector_app'@'localhost';

-- Activar automáticamente todos los roles asignados al iniciar sesión
SET DEFAULT ROLE ALL TO
    'docente_app'@'localhost',
    'secretaria_app'@'localhost',
    'rector_app'@'localhost';

FLUSH PRIVILEGES;

-- =============================================================================
-- 5. Triggers de auditoría automática sobre la tabla `calificaciones`
-- Registran usuario (USER()), acción, valor anterior/nuevo en JSON y fecha/hora.
-- =============================================================================

DROP TRIGGER IF EXISTS trg_calificaciones_after_insert;
DROP TRIGGER IF EXISTS trg_calificaciones_after_update;
DROP TRIGGER IF EXISTS trg_calificaciones_after_delete;

DELIMITER $$

-- Trigger AFTER INSERT: registra cada nueva calificación creada
CREATE TRIGGER trg_calificaciones_after_insert
AFTER INSERT ON calificaciones
FOR EACH ROW
BEGIN
    INSERT INTO auditoria_calificaciones (
        calificacion_id,
        matricula_id,
        asignatura_id,
        periodo,
        usuario_bd,
        accion,
        valor_anterior,
        valor_nuevo,
        fecha_hora
    ) VALUES (
        NEW.id,
        NEW.matricula_id,
        NEW.asignatura_id,
        NEW.periodo,
        USER(),
        'INSERT',
        NULL,
        JSON_OBJECT(
            'nota_parcial_1', NEW.nota_parcial_1,
            'nota_parcial_2', NEW.nota_parcial_2,
            'nota_final',     NEW.nota_final,
            'observacion',    NEW.observacion
        ),
        NOW()
    );
END$$

-- Trigger AFTER UPDATE: registra modificaciones en notas u observaciones
CREATE TRIGGER trg_calificaciones_after_update
AFTER UPDATE ON calificaciones
FOR EACH ROW
BEGIN
    INSERT INTO auditoria_calificaciones (
        calificacion_id,
        matricula_id,
        asignatura_id,
        periodo,
        usuario_bd,
        accion,
        valor_anterior,
        valor_nuevo,
        fecha_hora
    ) VALUES (
        NEW.id,
        NEW.matricula_id,
        NEW.asignatura_id,
        NEW.periodo,
        USER(),
        'UPDATE',
        JSON_OBJECT(
            'nota_parcial_1', OLD.nota_parcial_1,
            'nota_parcial_2', OLD.nota_parcial_2,
            'nota_final',     OLD.nota_final,
            'observacion',    OLD.observacion
        ),
        JSON_OBJECT(
            'nota_parcial_1', NEW.nota_parcial_1,
            'nota_parcial_2', NEW.nota_parcial_2,
            'nota_final',     NEW.nota_final,
            'observacion',    NEW.observacion
        ),
        NOW()
    );
END$$

-- Trigger AFTER DELETE: conserva evidencia si se elimina una calificación
CREATE TRIGGER trg_calificaciones_after_delete
AFTER DELETE ON calificaciones
FOR EACH ROW
BEGIN
    INSERT INTO auditoria_calificaciones (
        calificacion_id,
        matricula_id,
        asignatura_id,
        periodo,
        usuario_bd,
        accion,
        valor_anterior,
        valor_nuevo,
        fecha_hora
    ) VALUES (
        OLD.id,
        OLD.matricula_id,
        OLD.asignatura_id,
        OLD.periodo,
        USER(),
        'DELETE',
        JSON_OBJECT(
            'nota_parcial_1', OLD.nota_parcial_1,
            'nota_parcial_2', OLD.nota_parcial_2,
            'nota_final',     OLD.nota_final,
            'observacion',    OLD.observacion
        ),
        NULL,
        NOW()
    );
END$$

DELIMITER ;

-- =============================================================================
-- 6. Consultas de verificación de privilegios y triggers
-- =============================================================================
SHOW GRANTS FOR 'docente_app'@'localhost' USING 'rol_docente';
SHOW GRANTS FOR 'secretaria_app'@'localhost' USING 'rol_secretaria';
SHOW GRANTS FOR 'rector_app'@'localhost' USING 'rol_consulta_rectoria';
SHOW TRIGGERS FROM colegio_almitas_de_dios LIKE 'calificaciones';
