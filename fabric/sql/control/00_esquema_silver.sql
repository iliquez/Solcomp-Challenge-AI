-- Tarea 2.5 - Esquema de la capa silver del Lakehouse lh_gastos, donde viven las tablas de control (Spark SQL, idempotente).
-- Orden de ejecucion: 00, 01, 02, 03. Un solo comando por archivo.
CREATE SCHEMA IF NOT EXISTS silver
