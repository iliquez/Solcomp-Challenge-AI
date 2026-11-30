-- Tarea 2.5 - silver.etl_ejecucion: una fila por proceso ejecutado dentro de un lote. Spark SQL, idempotente.
-- Es la fuente del agente de seguimiento: estado, duracion y filas procesadas de cada proceso.
CREATE TABLE IF NOT EXISTS silver.etl_ejecucion (
    EjecucionId STRING NOT NULL COMMENT 'Identificador de la ejecucion (UUID generado por la carga)',
    LoteId STRING NOT NULL COMMENT 'Lote al que pertenece (silver.etl_lote.LoteId)',
    Proceso STRING NOT NULL COMMENT 'Proceso o notebook, por ejemplo CargaCatalogos, CargaGasto, CargaPresupuesto',
    Estado STRING NOT NULL COMMENT 'EnCurso, Exitoso o Fallido',
    FechaInicio TIMESTAMP NOT NULL COMMENT 'Inicio de la ejecucion',
    FechaFin TIMESTAMP COMMENT 'Fin de la ejecucion, NULL mientras esta EnCurso',
    DuracionSegundos DECIMAL(18,3) COMMENT 'Duracion en segundos (FechaFin - FechaInicio)',
    FilasProcesadas BIGINT COMMENT 'Filas procesadas por el proceso',
    MensajeError STRING COMMENT 'Mensaje de error si el estado es Fallido, NULL en otro caso',
    UsuarioCreacion STRING NOT NULL COMMENT 'Usuario que creo la fila (parametro del notebook, por defecto trusted-service-user)',
    FechaCreacion TIMESTAMP NOT NULL COMMENT 'Fecha y hora de creacion de la fila'
) USING DELTA
COMMENT 'Control de ejecuciones de los procesos de carga: estado, duracion, filas y error'
