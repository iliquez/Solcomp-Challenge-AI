-- Tarea 2.5 - silver.dq_rechazos: una fila por registro rechazado (cuarentena). Spark SQL, idempotente.
-- Cubre los 4 casos de 03_pruebas_controladas. Fecha y usuario del rechazo = FechaCreacion y UsuarioCreacion.
CREATE TABLE IF NOT EXISTS silver.dq_rechazos (
    RechazoId STRING NOT NULL COMMENT 'Identificador del rechazo (UUID generado por la carga)',
    LoteId STRING NOT NULL COMMENT 'Lote donde se detecto (silver.etl_lote.LoteId)',
    TablaOrigen STRING NOT NULL COMMENT 'Tabla o archivo de origen, por ejemplo detalle_documentos',
    LlaveNatural STRING COMMENT 'Llave natural del registro, por ejemplo linea_id=1, NULL si no se puede determinar',
    ReglaIncumplida STRING NOT NULL COMMENT 'Duplicado, ReferenciaInexistente, CampoObligatorio o ImporteInconsistente',
    Motivo STRING COMMENT 'Descripcion legible del incumplimiento',
    RegistroOriginal STRING COMMENT 'Registro rechazado tal como llego (texto), para revision',
    UsuarioCreacion STRING NOT NULL COMMENT 'Usuario que registro el rechazo (parametro del notebook, por defecto trusted-service-user)',
    FechaCreacion TIMESTAMP NOT NULL COMMENT 'Fecha y hora del rechazo'
) USING DELTA
COMMENT 'Cuarentena de registros que incumplen reglas de calidad'
