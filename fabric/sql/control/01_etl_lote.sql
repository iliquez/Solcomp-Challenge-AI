-- Tarea 2.5 - silver.etl_lote: una fila por archivo cargado (lote). Spark SQL, idempotente.
-- Idempotencia de la carga: antes de cargar un archivo, el proceso busca una fila con el mismo Sha256 y
-- Estado 'Exitoso'; si existe, no lo vuelve a cargar. El agente de seguimiento lee estado, filas y tiempos.
-- Los id son UUID generados por el proceso (uuid()): Spark SQL no tiene IDENTITY.
-- Nombres de columna en PascalCase; los valores de dominio tambien (Inicial, Exitoso, ...).
CREATE TABLE IF NOT EXISTS silver.etl_lote (
    LoteId STRING NOT NULL COMMENT 'Identificador del lote (UUID generado por la carga)',
    Archivo STRING NOT NULL COMMENT 'Ruta relativa del archivo, por ejemplo 01_inicial/detalle_documentos.csv',
    Sha256 STRING NOT NULL COMMENT 'SHA-256 del archivo, se compara contra MANIFIESTO.json',
    TipoLote STRING NOT NULL COMMENT 'Inicial, Incremental o Prueba (archivos de 03_pruebas_controladas)',
    FilasLeidas BIGINT COMMENT 'Filas de datos leidas del archivo',
    FilasCargadas BIGINT COMMENT 'Filas que llegaron a la tabla de hechos o dimension',
    FilasRechazadas BIGINT COMMENT 'Filas enviadas a dq_rechazos',
    WatermarkFechaActualizacion TIMESTAMP COMMENT 'fecha_actualizacion del lote de extraccion (marca de agua)',
    Estado STRING NOT NULL COMMENT 'EnCurso, Exitoso o Fallido',
    FechaInicio TIMESTAMP NOT NULL COMMENT 'Inicio de la carga del lote',
    FechaFin TIMESTAMP COMMENT 'Fin de la carga, NULL mientras el lote esta EnCurso',
    UsuarioCreacion STRING NOT NULL COMMENT 'Usuario que creo la fila (parametro del notebook, por defecto trusted-service-user)',
    FechaCreacion TIMESTAMP NOT NULL COMMENT 'Fecha y hora de creacion de la fila'
) USING DELTA
COMMENT 'Control de lotes de carga: archivo, hash, filas, marca de agua y estado'
