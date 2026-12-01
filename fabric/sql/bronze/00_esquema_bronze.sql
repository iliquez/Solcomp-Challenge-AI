-- Tarea 3.1 - Esquema de la capa bronze (staging) del Lakehouse lh_gastos (Spark SQL, idempotente).
-- Las tablas de bronze se llaman stg_<origen>_<nombre_fuente> en snake_case (por ejemplo stg_file_detalle_documentos) y las crea
-- la carga a staging (tareas 3.2 y 3.3). Ver docs/arquitectura/capas-y-nomenclatura.md.
CREATE SCHEMA IF NOT EXISTS bronze
