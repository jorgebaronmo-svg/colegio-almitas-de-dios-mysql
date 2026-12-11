# Diagrama Entidad-Relación — Colegio Almitas de Dios

Modelo relacional de la base de datos `colegio_almitas_de_dios` generado a partir de [sql/01_schema.sql](file:///d:/Clase%20Admin%20base%20de%20datos/Colegio_Almitas_de_Dios/sql/01_schema.sql).

```mermaid
erDiagram
    sedes_institucion {
        int id PK
        varchar codigo_sede UK
        varchar nombre UK
        varchar direccion
        varchar ciudad
        varchar telefono
        varchar correo_contacto
        tinyint activa
        datetime fecha_creacion
    }

    niveles_grados {
        int id PK
        varchar codigo_grado UK
        varchar nivel
        varchar nombre_grado UK
        tinyint orden_grado
        smallint cupo_maximo
        varchar jornada UK
    }

    estudiantes {
        bigint id PK
        varchar tipo_documento UK
        varchar numero_documento UK
        varchar nombres
        varchar apellidos
        date fecha_nacimiento
        char genero
        varchar correo
        varchar telefono
        varchar direccion
        varchar acudiente_nombre
        varchar acudiente_telefono
        varchar estado
        int sede_id FK
        datetime fecha_registro
        datetime fecha_actualizacion
    }

    asignaturas {
        int id PK
        varchar codigo_asignatura UK
        varchar nombre UK
        varchar area_academica
        varchar nivel_aplica UK
        tinyint intensidad_horaria
        tinyint activa
    }

    matriculas {
        bigint id PK
        varchar codigo_matricula UK
        bigint estudiante_id FK,UK
        int grado_id FK
        int sede_id FK
        smallint anio_lectivo UK
        date fecha_matricula
        varchar estado
        varchar observaciones
        datetime fecha_creacion
    }

    calificaciones {
        bigint id PK
        bigint matricula_id FK,UK
        int asignatura_id FK,UK
        tinyint periodo UK
        decimal nota_parcial_1
        decimal nota_parcial_2
        decimal nota_final
        varchar observacion
        datetime fecha_registro
        datetime fecha_actualizacion
    }

    auditoria_calificaciones {
        bigint id PK
        bigint calificacion_id
        bigint matricula_id
        int asignatura_id
        tinyint periodo
        varchar usuario_bd
        varchar accion
        json valor_anterior
        json valor_nuevo
        datetime fecha_hora
    }

    sedes_institucion ||--o{ estudiantes : "alberga (sede_id)"
    sedes_institucion ||--o{ matriculas : "registra (sede_id)"
    estudiantes ||--o{ matriculas : "realiza (estudiante_id)"
    niveles_grados ||--o{ matriculas : "agrupa (grado_id)"
    matriculas ||--o{ calificaciones : "contiene (matricula_id)"
    asignaturas ||--o{ calificaciones : "evalua (asignatura_id)"
    calificaciones ||..o{ auditoria_calificaciones : "audita por triggers (sin FK)"
```

## Resumen de Relaciones

| Tabla Origen | Relación | Tabla Destino | Mecanismo |
| :--- | :---: | :--- | :--- |
| `sedes_institucion` | `1 : N` | `estudiantes` | `fk_estudiantes_sede` (`sede_id`) |
| `sedes_institucion` | `1 : N` | `matriculas` | `fk_matriculas_sede` (`sede_id`) |
| `estudiantes` | `1 : N` | `matriculas` | `fk_matriculas_est` (`estudiante_id`) |
| `niveles_grados` | `1 : N` | `matriculas` | `fk_matriculas_grado` (`grado_id`) |
| `matriculas` | `1 : N` | `calificaciones` | `fk_calif_matricula` (`matricula_id`) |
| `asignaturas` | `1 : N` | `calificaciones` | `fk_calif_asignatura` (`asignatura_id`) |
| `calificaciones` | `1 : N` (lógica) | `auditoria_calificaciones` | Triggers en [sql/03_security_audit.sql](file:///d:/Clase%20Admin%20base%20de%20datos/Colegio_Almitas_de_Dios/sql/03_security_audit.sql) (sin FK para conservar historial tras `DELETE`) |
