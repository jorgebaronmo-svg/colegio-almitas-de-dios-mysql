# Sistema de Gestión Académica — Colegio Almitas de Dios

Proyecto académico de Administración de Bases de Datos implementado sobre **MySQL 8.0.46+** en **Windows 11**, diseñado con scripts SQL idempotentes, control de acceso basado en roles (RBAC), auditoría automática con triggers, automatización con eventos programados, optimización mediante índices compuestos y utilidades de respaldo/recuperación en PowerShell.

---

## 1. Arquitectura del Proyecto

```text
Colegio_Almitas_de_Dios/
├── sql/
│   ├── 01_schema.sql             # Base de datos, tablas InnoDB, PK, FK, UNIQUE y CHECK
│   ├── 02_seed_data.sql          # Datos institucionales y carga masiva (>= 500 matrículas)
│   ├── 03_security_audit.sql     # Roles, usuarios locales, REVOKE y triggers de auditoría
│   ├── 04_automation_events.sql  # Event Scheduler, tabla de resumen y eventos diario/mensual
│   ├── 05_indexes_explain.sql    # Diagnóstico de almacenamiento/memoria e índices + EXPLAIN
│   └── 06_physical_resources.sql # Inspección de InnoDB, tablespaces, archivos .ibd y Buffer Pool
├── scripts/
│   ├── backup_colegio.ps1        # Respaldo lógico completo con marca de tiempo
│   └── restore_colegio.ps1       # Restauración ante fallos desde archivo .sql
├── backups/                      # Carpeta generada automáticamente (ignorada en Git)
├── .gitignore
└── README.md
```

### Modelo de Datos (`colegio_almitas_de_dios`)
- **Motor y codificación:** `InnoDB`, `utf8mb4` / `utf8mb4_0900_ai_ci`.
- **Tablas principales:**
  - `sedes_institucion`: Sedes físicas del colegio.
  - `niveles_grados`: Grados académicos de Primaria (1° a 5°) y Bachillerato (6° a 11°).
  - `estudiantes`: Datos personales, acudiente y estado académico.
  - `asignaturas`: Materias del plan curricular e intensidad horaria.
  - `matriculas`: Vinculación única por estudiante y año lectivo.
  - `calificaciones`: Notas por matrícula, asignatura y período (escala 0.00 a 5.00).
  - `auditoria_calificaciones`: Bitácora JSON de `INSERT`, `UPDATE` y `DELETE` sobre notas.
  - `reportes_resumen_academico`: Consolidado diario generado automáticamente por grado.

---

## 2. Orden Exacto de Ejecución

Abrir **MySQL Workbench** conectado como usuario administrador (`root`) sobre Windows 11 y ejecutar los scripts **en este orden estricto**:

1. **`sql/01_schema.sql`** — Crea la base de datos `colegio_almitas_de_dios` y las 7 tablas base.
2. **`sql/02_seed_data.sql`** — Inserta sedes, grados, asignaturas, estudiantes reales y ejecuta un procedimiento temporal que genera **550 matrículas** y **1,650 calificaciones** de prueba (eliminando el procedimiento al finalizar).
3. **`sql/03_security_audit.sql`** — Crea los roles (`rol_docente`, `rol_secretaria`, `rol_consulta_rectoria`), los usuarios locales (`docente_app@localhost`, `secretaria_app@localhost`, `rector_app@localhost`), aplica mínimo privilegio con ejemplo de `REVOKE` y crea los triggers de auditoría sobre `calificaciones`.
4. **`sql/04_automation_events.sql`** — Activa `event_scheduler = ON`, crea `reportes_resumen_academico` y programa los eventos `evt_resumen_academico_diario` (diario) y `evt_limpieza_auditoria_mensual` (mensual, retención de 180 días).
5. **`sql/05_indexes_explain.sql`** — Consulta el tamaño en MB de datos/índices, revisa `innodb_buffer_pool_size` y compara el plan `EXPLAIN` de un reporte complejo **sin índices compuestos vs. con índices compuestos**.
6. **`sql/06_physical_resources.sql`** — Inspecciona el almacenamiento físico (`@@datadir`, `innodb_file_per_table`, tablespaces y archivos `.ibd` en `INFORMATION_SCHEMA.FILES` / `INNODB_TABLESPACES`), ocupación del `Buffer Pool` en RAM y tipos de datos por tabla.

> Todos los scripts son **idempotentes**, por lo que pueden volver a ejecutarse sin generar duplicados ni errores de objetos ya existentes.

---

## 3. Respaldo y Recuperación en Windows 11 (PowerShell)

Desde la carpeta raíz del proyecto en PowerShell:
- **Verificar politica de  ejecucion de powershell:**
Verificar que la politica de ejecucion no este restringida:
```powershell
  Get-ExecutionPolicy
  ```
Si el comando retorna Restricted, se debe ejecutar el siguiente comando para hacer un bypass temporal:
```powershell
  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
  ```
  
- **Generar respaldo completo:**
  ```powershell
  .\scripts\backup_colegio.ps1 -User root
  ```
  Crea `backups\colegio_almitas_YYYYMMDD_HHMMSS.sql` detectando automáticamente `mysqldump.exe` en `C:\Program Files\MySQL\MySQL Server 8.0\bin` (o rutas equivalentes).

- **Restaurar un respaldo (prueba de recuperación ante fallos):**
  ```powershell
  .\scripts\restore_colegio.ps1 -BackupFile .\backups\colegio_almitas_20261210_214500.sql -User root
  ```

---

## 4. Organización del Equipo (3 Integrantes)

| Rol | Integrante | Responsabilidades Principales | Artefactos a Cargo |
| :--- | :--- | :--- | :--- |
| **1. Arquitecto de Datos** | Integrante 1 | Diseño del modelo relacional, integridad referencial, restricciones `CHECK`/`UNIQUE`, carga inicial y generación masiva de datos de prueba. | `sql/01_schema.sql`<br>`sql/02_seed_data.sql` |
| **2. DBA de Seguridad y Automatización** | Integrante 2 | Modelo RBAC (`CREATE ROLE`, `GRANT`, `REVOKE`), usuarios locales, triggers de auditoría JSON y programación de eventos automáticos. | `sql/03_security_audit.sql`<br>`sql/04_automation_events.sql` |
| **3. DBA de Rendimiento y Continuidad** | Integrante 3 | Diagnóstico de almacenamiento y `Buffer Pool`, optimización con índices compuestos (`EXPLAIN`), scripts PowerShell de respaldo/restauración y documentación. | `sql/05_indexes_explain.sql`<br>`scripts/*.ps1`<br>`README.md`, `.gitignore` |
