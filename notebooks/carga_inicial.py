# Tarea 3.3 - Carga del lote 01_inicial: CSV -> bronze.stg_file_* -> gold.fact_gastos y gold.fact_gastos_presupuesto.
# Notebook PySpark de Fabric con lh_gastos como Lakehouse predeterminado. Requiere haber ejecutado fabric/sql/ (2.5, 2.7,
# 3.1) y la carga de catalogos (3.2): las dimensiones deben estar cargadas para resolver las llaves.
#
# Flujo (una fila en silver.etl_lote por archivo y una en silver.etl_ejecucion por proceso; EnCurso -> Exitoso/Fallido):
#   1. Bronce: copia fiel de documentos.csv, detalle_documentos.csv y presupuestos.csv (todo texto) + LoteId, FechaCarga y
#      UsuarioCarga. En el lote Inicial se sobrescribe (repetir la carga no duplica); un incremental se agrega.
#   2. Gasto: cada linea de detalle se integra con su cabecera, se validan los importes con reglas_calculo.validar_importes
#      (3.4) y se resuelve cada llave de negocio a su llave sustituta (Sk). MERGE por LineaId en gold.fact_gastos.
#   3. Presupuesto: periodo AAAA-MM -> AAAA-MM-01; MERGE por FechaPresupuesto + SucursalSk + ArticuloSk.
# Reglas (docs/arquitectura/grano-y-decisiones.md y hechos.md):
#   - Llave que no existe en su dimension -> -1 "Desconocido"; la fila se carga y el caso se registra en silver.dq_rechazos
#     (ReferenciaInexistente). Fecha invalida o fuera de dim_fecha -> NULL.
#   - No se cargan (van a silver.dq_rechazos): CampoObligatorio, Duplicado (misma LineaId o misma llave de presupuesto en el
#     lote), ImporteInconsistente y linea sin cabecera (ReferenciaInexistente).
#   - total_documento del origen no se carga (se calcula en el modelo semantico).
#   - Valores de dominio en PascalCase: VIGENTE -> Vigente, GASTO -> Gasto antes de buscarlos en las dimensiones.
#   - Idempotencia: si el SHA-256 del archivo ya tiene un lote Exitoso en silver.etl_lote, se omite.
#   shortcut: lineas ya cargadas en un lote anterior (MERGE sin insercion) no se registran como Duplicado; subir en la fase
#   del incremental. Documentos repetidos en el mismo lote se deduplican por documento_id sin registrarlos.
import hashlib
import os
import uuid
from datetime import datetime
from decimal import Decimal

from delta.tables import DeltaTable
from pyspark import StorageLevel
from pyspark.sql import Window
from pyspark.sql import functions as F

# PARAMETROS (celda "parameter cell"): usuario de UsuarioCarga/UsuarioCreacion (vacio = trusted-service-user) y lote.
USUARIO = ""
LOTE = "01_inicial"

RAIZ_LOCAL = "/lakehouse/default/Files/raw"                                        # para calcular el SHA-256
RAIZ_SPARK = "Files/raw"                                                           # para leer con Spark
REGLAS = "/lakehouse/default/Files/scripts/notebooks/reglas_calculo.py"            # copia de notebooks/reglas_calculo.py

_usuario = (USUARIO or "").strip() or "trusted-service-user"
TIPO_LOTE = "Inicial" if LOTE.startswith("01") else "Incremental"
META = ("LoteId", "FechaCarga", "UsuarioCarga")
ESPERADOS = {"01_inicial": {"documentos": 1_225_000, "detalle_documentos": 4_900_000, "presupuestos": 50_400}}

_g = {}
exec(compile(open(REGLAS, encoding="utf-8").read(), "reglas_calculo.py", "exec"), _g)   # validar_importes (3.4)
validar_importes = _g["validar_importes"]


def nombre_staging(origen, fuente):
    return f"stg_{origen}_{fuente}".lower()      # Spark guarda los nombres de tabla en minusculas: se usa snake_case


def sha256(ruta):
    h = hashlib.sha256()
    with open(ruta, "rb") as f:
        for bloque in iter(lambda: f.read(4 << 20), b""):
            h.update(bloque)
    return h.hexdigest()


def tc(columna, tipo):
    """try_cast: un valor invalido da NULL en lugar de detener la carga (Spark 4 usa ANSI por defecto)."""
    return F.expr(f"try_cast({columna} as {tipo})")


# ---- Control: silver.etl_lote y silver.etl_ejecucion --------------------------------------------------------------
S_LOTE = ("LoteId string, Archivo string, Sha256 string, TipoLote string, FilasLeidas bigint, FilasCargadas bigint, "
          "FilasRechazadas bigint, WatermarkFechaActualizacion timestamp, Estado string, FechaInicio timestamp, "
          "FechaFin timestamp, UsuarioCreacion string, FechaCreacion timestamp")
S_EJEC = ("EjecucionId string, LoteId string, Proceso string, Estado string, FechaInicio timestamp, FechaFin timestamp, "
          "DuracionSegundos decimal(18,3), FilasProcesadas bigint, MensajeError string, UsuarioCreacion string, "
          "FechaCreacion timestamp")


def abrir_lote(archivo, sha):
    lote_id, ahora = str(uuid.uuid4()), datetime.now()
    spark.createDataFrame([(lote_id, archivo, sha, TIPO_LOTE, None, None, None, None, "EnCurso", ahora, None, _usuario, ahora)],
                          S_LOTE).write.format("delta").mode("append").saveAsTable("silver.etl_lote")
    return lote_id


def cerrar_lote(lote_id, estado, leidas, cargadas, rechazadas, watermark=None):
    DeltaTable.forName(spark, "silver.etl_lote").update(
        F.col("LoteId") == lote_id,
        {"Estado": F.lit(estado), "FechaFin": F.current_timestamp(), "FilasLeidas": F.lit(leidas),
         "FilasCargadas": F.lit(cargadas), "FilasRechazadas": F.lit(rechazadas),
         "WatermarkFechaActualizacion": F.lit(watermark).cast("timestamp")})


def abrir_ejecucion(lote_id, proceso):
    ejec_id, ahora = str(uuid.uuid4()), datetime.now()
    spark.createDataFrame([(ejec_id, lote_id, proceso, "EnCurso", ahora, None, None, None, None, _usuario, ahora)],
                          S_EJEC).write.format("delta").mode("append").saveAsTable("silver.etl_ejecucion")
    return ejec_id, ahora


def cerrar_ejecucion(ejec_id, inicio, estado, filas, error=None):
    seg = Decimal(str(round((datetime.now() - inicio).total_seconds(), 3)))
    DeltaTable.forName(spark, "silver.etl_ejecucion").update(
        F.col("EjecucionId") == ejec_id,
        {"Estado": F.lit(estado), "FechaFin": F.current_timestamp(), "DuracionSegundos": F.lit(seg).cast("decimal(18,3)"),
         "FilasProcesadas": F.lit(filas), "MensajeError": F.lit(error).cast("string")})


def a_rechazos(df, lote_id, tabla, regla, motivo, llave):
    """df trae _raw (JSON del registro tal como llego); regla, motivo y llave son columnas o expresiones."""
    (df.select(F.expr("uuid()").alias("RechazoId"), F.lit(lote_id).alias("LoteId"), F.lit(tabla).alias("TablaOrigen"),
               llave.alias("LlaveNatural"), regla.alias("ReglaIncumplida"), motivo.alias("Motivo"),
               F.col("_raw").alias("RegistroOriginal"), F.lit(_usuario).alias("UsuarioCreacion"),
               F.current_timestamp().alias("FechaCreacion"))
       .write.format("delta").mode("append").saveAsTable("silver.dq_rechazos"))


def insertados(tabla):
    m = spark.sql(f"DESCRIBE HISTORY {tabla} LIMIT 1").select("operationMetrics").first()[0]
    return int(m.get("numTargetRowsInserted", 0))


# ---- Bronce ---------------------------------------------------------------------------------------------------------
def cargar_bronce(fuente, lote_id):
    archivo = f"{LOTE}/{fuente}.csv"
    stg = (spark.read.option("header", True).csv(f"{RAIZ_SPARK}/{archivo}")             # sin inferSchema: todo texto
           .withColumn("LoteId", F.lit(lote_id)).withColumn("FechaCarga", F.current_timestamp())
           .withColumn("UsuarioCarga", F.lit(_usuario)))
    escritura = stg.write.format("delta")
    if TIPO_LOTE == "Inicial":                    # el inicial sobrescribe (repetirlo no duplica); un incremental agrega
        escritura = escritura.option("overwriteSchema", True).mode("overwrite")
    else:
        escritura = escritura.mode("append")
    escritura.saveAsTable(f"bronze.{nombre_staging('file', fuente)}")
    return spark.table(f"bronze.{nombre_staging('file', fuente)}").filter(F.col("LoteId") == lote_id)


def raw_json(df):
    return F.to_json(F.struct(*[c for c in df.columns if c not in META]))


def destino_sk(tabla):
    return {"dim_sucursal": "SucursalSk", "dim_articulo": "ArticuloSk", "dim_operador": "OperadorSk",
            "dim_tercero": "TerceroSk", "dim_estado_documento": "EstadoDocumentoSk",
            "dim_tipo_documento": "TipoDocumentoSk"}[tabla]


# ---- Gasto ----------------------------------------------------------------------------------------------------------
def cargar_gastos(bz_doc, bz_det, lote_det):
    doc = bz_doc.select(
        tc("documento_id", "int").alias("documento_id"), tc("fecha_documento", "date").alias("fecha_documento"),
        tc("sucursal_id", "int").alias("sucursal_id"), tc("operador_id", "int").alias("operador_id"),
        tc("tercero_id", "int").alias("tercero_id"), F.initcap(F.lower(F.col("tipo"))).alias("tipo"),
        F.initcap(F.lower(F.col("estado"))).alias("estado"), tc("fecha_vencimiento", "date").alias("fecha_vencimiento"),
        tc("fecha_actualizacion", "timestamp").alias("fecha_actualizacion"), F.lit(True).alias("_doc_ok")
    ).filter(F.col("documento_id").isNotNull()).dropDuplicates(["documento_id"])      # total_documento no se carga

    det = bz_det.select(
        F.col("linea_id").alias("_linea_raw"), raw_json(bz_det).alias("_raw"),
        tc("linea_id", "int").alias("linea_id"), tc("documento_id", "int").alias("documento_id"),
        tc("articulo_id", "int").alias("articulo_id"), tc("cantidad", "int").alias("cantidad"),
        tc("precio_unitario", "decimal(18,2)").alias("precio_unitario"), tc("descuento_pct", "int").alias("descuento_pct"),
        tc("base_neta", "decimal(18,2)").alias("base_neta"), tc("impuesto", "decimal(18,2)").alias("impuesto"),
        tc("total_linea", "decimal(18,2)").alias("total_linea"))

    j = det.join(doc, "documento_id", "left")
    j = validar_importes(j)                                                            # BaseNetaCalc ... ReglaIncumplida
    j = j.withColumn("_rn", F.when(F.col("linea_id").isNotNull(),
                                   F.row_number().over(Window.partitionBy("linea_id").orderBy(F.lit(1)))))
    regla = (F.when(F.col("linea_id").isNull() | F.col("documento_id").isNull(), "CampoObligatorio")
             .when(F.col("_rn") > 1, "Duplicado")
             .when(F.col("_doc_ok").isNull(), "ReferenciaInexistente")
             .when(F.col("fecha_actualizacion").isNull(), "CampoObligatorio")
             .otherwise(F.col("ReglaIncumplida")))
    motivo = (F.when(F.col("linea_id").isNull() | F.col("documento_id").isNull(), "linea_id o documento_id no es un entero")
              .when(F.col("_rn") > 1, "linea_id repetido en el lote")
              .when(F.col("_doc_ok").isNull(), "la linea no tiene cabecera en documentos")
              .when(F.col("fecha_actualizacion").isNull(), "fecha_actualizacion vacia o invalida")
              .when(F.col("ReglaIncumplida") == "CampoObligatorio", "falta cantidad, precio_unitario o descuento_pct")
              .when(F.col("ReglaIncumplida") == "ImporteInconsistente", "base_neta, impuesto o total_linea no coinciden con el calculo"))
    j = j.withColumn("_regla", regla).withColumn("_motivo", motivo)

    for tabla, col_negocio, origen, destino in [
            ("dim_sucursal", "SucursalId", "sucursal_id", "_sk_suc"), ("dim_articulo", "ArticuloId", "articulo_id", "_sk_art"),
            ("dim_operador", "OperadorId", "operador_id", "_sk_ope"), ("dim_tercero", "TerceroId", "tercero_id", "_sk_ter"),
            ("dim_estado_documento", "EstadoCodigo", "estado", "_sk_est"), ("dim_tipo_documento", "TipoCodigo", "tipo", "_sk_tip")]:
        dim = F.broadcast(spark.table(f"gold.{tabla}").select(F.col(col_negocio).alias("_bk" + destino),
                                                                F.col(destino_sk(tabla)).alias(destino)))
        j = j.join(dim, j[origen] == dim["_bk" + destino], "left").drop("_bk" + destino)
    cal = F.broadcast(spark.table("gold.dim_fecha").select(F.col("Fecha").alias("_fecha_ok")))
    j = j.join(cal, j["fecha_documento"] == cal["_fecha_ok"], "left").persist(StorageLevel.MEMORY_AND_DISK)

    leidas = bz_det.count()
    malas = j.filter(F.col("_regla").isNotNull())
    rechazadas = malas.count()
    if rechazadas:
        a_rechazos(malas, lote_det, "detalle_documentos", F.col("_regla"), F.col("_motivo"),
                   F.concat(F.lit("linea_id="), F.col("_linea_raw")))
    buenas = j.filter(F.col("_regla").isNull())
    desconocidas = 0
    for origen, sk, dim in [("sucursal_id", "_sk_suc", "dim_sucursal"), ("articulo_id", "_sk_art", "dim_articulo"),
                            ("operador_id", "_sk_ope", "dim_operador"), ("tercero_id", "_sk_ter", "dim_tercero"),
                            ("estado", "_sk_est", "dim_estado_documento"), ("tipo", "_sk_tip", "dim_tipo_documento")]:
        sin = buenas.filter(F.col(sk).isNull())
        n = sin.count()
        if n:
            desconocidas += n
            a_rechazos(sin, lote_det, "detalle_documentos", F.lit("ReferenciaInexistente"),
                       F.concat(F.lit(f"{origen} "), F.coalesce(F.col(origen).cast("string"), F.lit("vacio")),
                                F.lit(f" no existe en {dim}; se carga con -1")),
                       F.concat(F.lit("linea_id="), F.col("_linea_raw")))
    fuera_calendario = buenas.filter(F.col("fecha_documento").isNotNull() & F.col("_fecha_ok").isNull()).count()

    sk = lambda c: F.coalesce(F.col(c), F.lit(-1)).cast("bigint")
    hechos = buenas.select(
        sk("_sk_suc").alias("SucursalSk"), sk("_sk_art").alias("ArticuloSk"), sk("_sk_ope").alias("OperadorSk"),
        sk("_sk_ter").alias("TerceroSk"), sk("_sk_est").alias("EstadoDocumentoSk"), sk("_sk_tip").alias("TipoDocumentoSk"),
        F.when(F.col("_fecha_ok").isNotNull(), F.col("fecha_documento")).alias("FechaDocumento"),
        F.col("fecha_vencimiento").alias("FechaVencimiento"), F.col("fecha_actualizacion").alias("FechaActualizacion"),
        F.col("documento_id").alias("DocumentoId"), F.col("linea_id").alias("LineaId"), F.col("cantidad").alias("Cantidad"),
        F.col("precio_unitario").alias("PrecioUnitario"), F.col("descuento_pct").alias("DescuentoPct"),
        F.col("base_neta").alias("BaseNeta"), F.col("impuesto").alias("Impuesto"), F.col("total_linea").alias("TotalLinea"),
        F.current_timestamp().alias("FechaCarga"), F.lit(_usuario).alias("UsuarioCarga"))
    (DeltaTable.forName(spark, "gold.fact_gastos").alias("t").merge(hechos.alias("s"), "t.LineaId = s.LineaId")
        .whenNotMatchedInsertAll().execute())
    cargadas = insertados("gold.fact_gastos")
    watermark = doc.agg(F.max("fecha_actualizacion")).first()[0]
    j.unpersist()
    print(f"   gasto: {leidas} leidas, {cargadas} cargadas, {rechazadas} rechazadas, {desconocidas} con llave -1, "
          f"{fuera_calendario} con fecha fuera de dim_fecha")
    return leidas, cargadas, rechazadas, watermark


# ---- Presupuesto ----------------------------------------------------------------------------------------------------
def cargar_presupuesto(bz, lote_id):
    p = bz.select(
        F.col("periodo").alias("_periodo_raw"), raw_json(bz).alias("_raw"),
        tc("concat(periodo, '-01')", "date").alias("FechaPresupuesto"), tc("sucursal_id", "int").alias("sucursal_id"),
        tc("articulo_id", "int").alias("articulo_id"), tc("importe_presupuesto", "decimal(18,2)").alias("importe"))
    p = p.withColumn("_rn", F.row_number().over(Window.partitionBy("FechaPresupuesto", "sucursal_id", "articulo_id").orderBy(F.lit(1))))
    p = p.withColumn("_regla", F.when(F.col("FechaPresupuesto").isNull() | F.col("importe").isNull()
                                      | F.col("sucursal_id").isNull() | F.col("articulo_id").isNull(), "CampoObligatorio")
                     .when(F.col("_rn") > 1, "Duplicado"))
    p = p.withColumn("_motivo", F.when(F.col("_regla") == "CampoObligatorio", "falta periodo, sucursal_id, articulo_id o importe")
                     .when(F.col("_regla") == "Duplicado", "periodo + sucursal + articulo repetido en el lote"))
    for tabla, col_negocio, origen, destino in [("dim_sucursal", "SucursalId", "sucursal_id", "_sk_suc"),
                                                ("dim_articulo", "ArticuloId", "articulo_id", "_sk_art")]:
        dim = F.broadcast(spark.table(f"gold.{tabla}").select(F.col(col_negocio).alias("_bk" + destino),
                                                                F.col(destino_sk(tabla)).alias(destino)))
        p = p.join(dim, p[origen] == dim["_bk" + destino], "left").drop("_bk" + destino)
    cal = F.broadcast(spark.table("gold.dim_fecha").select(F.col("Fecha").alias("_fecha_ok")))
    p = p.join(cal, p["FechaPresupuesto"] == cal["_fecha_ok"], "left").persist(StorageLevel.MEMORY_AND_DISK)

    leidas = bz.count()
    malas = p.filter(F.col("_regla").isNotNull())
    rechazadas = malas.count()
    if rechazadas:
        a_rechazos(malas, lote_id, "presupuestos", F.col("_regla"), F.col("_motivo"),
                   F.concat(F.lit("periodo="), F.coalesce(F.col("_periodo_raw"), F.lit("")), F.lit(" sucursal_id="),
                            F.coalesce(F.col("sucursal_id").cast("string"), F.lit("")), F.lit(" articulo_id="),
                            F.coalesce(F.col("articulo_id").cast("string"), F.lit(""))))
    buenas = p.filter(F.col("_regla").isNull())
    desconocidas = 0
    for origen, sk_col, dim in [("sucursal_id", "_sk_suc", "dim_sucursal"), ("articulo_id", "_sk_art", "dim_articulo")]:
        sin = buenas.filter(F.col(sk_col).isNull())
        n = sin.count()
        if n:
            desconocidas += n
            a_rechazos(sin, lote_id, "presupuestos", F.lit("ReferenciaInexistente"),
                       F.concat(F.lit(f"{origen} "), F.col(origen).cast("string"), F.lit(f" no existe en {dim}; se carga con -1")),
                       F.concat(F.lit("periodo="), F.col("_periodo_raw"), F.lit(" "), F.lit(origen + "="), F.col(origen).cast("string")))
    hechos = buenas.select(
        F.coalesce(F.col("_sk_suc"), F.lit(-1)).cast("bigint").alias("SucursalSk"),
        F.coalesce(F.col("_sk_art"), F.lit(-1)).cast("bigint").alias("ArticuloSk"),
        F.when(F.col("_fecha_ok").isNotNull(), F.col("FechaPresupuesto")).alias("FechaPresupuesto"),
        F.col("importe").alias("ImportePresupuesto"), F.current_timestamp().alias("FechaCarga"),
        F.lit(_usuario).alias("UsuarioCarga"))
    (DeltaTable.forName(spark, "gold.fact_gastos_presupuesto").alias("t")
        .merge(hechos.alias("s"), "t.FechaPresupuesto <=> s.FechaPresupuesto AND t.SucursalSk = s.SucursalSk AND t.ArticuloSk = s.ArticuloSk")
        .whenNotMatchedInsertAll().execute())
    cargadas = insertados("gold.fact_gastos_presupuesto")
    p.unpersist()
    print(f"   presupuesto: {leidas} leidas, {cargadas} cargadas, {rechazadas} rechazadas, {desconocidas} con llave -1")
    return leidas, cargadas, rechazadas


# ---- Orquestacion ---------------------------------------------------------------------------------------------------
def ya_cargado(sha):
    return spark.table("silver.etl_lote").filter((F.col("Sha256") == sha) & (F.col("Estado") == "Exitoso")).limit(1).count() > 0


fuentes = [f for f in ("documentos", "detalle_documentos", "presupuestos") if os.path.exists(f"{RAIZ_LOCAL}/{LOTE}/{f}.csv")]
shas = {f: sha256(f"{RAIZ_LOCAL}/{LOTE}/{f}.csv") for f in fuentes}
pendientes = [f for f in fuentes if not ya_cargado(shas[f])]
for f in fuentes:
    if f not in pendientes:
        print(f"OMITIDO  {LOTE}/{f}.csv: ya cargado (mismo SHA-256)")

lotes = {f: abrir_lote(f"{LOTE}/{f}.csv", shas[f]) for f in pendientes}
bronce = {}
try:
    # 1. Bronce
    for f in pendientes:
        ejec, ini = abrir_ejecucion(lotes[f], "CargaBronce")
        try:
            bronce[f] = cargar_bronce(f, lotes[f])
            n = bronce[f].count()
            cerrar_ejecucion(ejec, ini, "Exitoso", n)
            print(f"BRONCE   {f}: {n} filas en bronze.{nombre_staging('file', f)}")
        except Exception as e:
            cerrar_ejecucion(ejec, ini, "Fallido", 0, str(e)[:2000])
            raise

    # 2. Gasto: documentos y detalle se cargan juntos
    if "documentos" in pendientes and "detalle_documentos" in pendientes:
        ejec, ini = abrir_ejecucion(lotes["detalle_documentos"], "CargaGastos")
        try:
            leidas, cargadas, rechazadas, watermark = cargar_gastos(bronce["documentos"], bronce["detalle_documentos"],
                                                                   lotes["detalle_documentos"])
            cerrar_ejecucion(ejec, ini, "Exitoso", leidas)
            cerrar_lote(lotes["detalle_documentos"], "Exitoso", leidas, cargadas, rechazadas, watermark)
            nd = bronce["documentos"].count()
            cerrar_lote(lotes["documentos"], "Exitoso", nd, nd, 0, watermark)
        except Exception as e:
            cerrar_ejecucion(ejec, ini, "Fallido", 0, str(e)[:2000])
            raise

    # 3. Presupuesto
    if "presupuestos" in pendientes:
        ejec, ini = abrir_ejecucion(lotes["presupuestos"], "CargaPresupuesto")
        try:
            leidas, cargadas, rechazadas = cargar_presupuesto(bronce["presupuestos"], lotes["presupuestos"])
            cerrar_ejecucion(ejec, ini, "Exitoso", leidas)
            cerrar_lote(lotes["presupuestos"], "Exitoso", leidas, cargadas, rechazadas)
        except Exception as e:
            cerrar_ejecucion(ejec, ini, "Fallido", 0, str(e)[:2000])
            raise
except Exception as e:
    for f, lote_id in lotes.items():          # los lotes que no se cerraron quedan Fallido
        estado = spark.table("silver.etl_lote").filter(F.col("LoteId") == lote_id).select("Estado").first()[0]
        if estado == "EnCurso":
            cerrar_lote(lote_id, "Fallido", 0, 0, 0)
    raise

# ---- Verificacion del lote incremental -------------------------------------------------------------------------------
# Esperado tras 01_inicial + 02_incremental: bronce y gold acumulan los dos lotes; presupuesto no cambia (el incremental no lo trae).
if LOTE == "02_incremental" and pendientes:
    verif = {"documentos_del_lote": bronce["documentos"].count(), "detalle_del_lote": bronce["detalle_documentos"].count(),
             "bronce_documentos": spark.table("bronze.stg_file_documentos").count(),
             "bronce_detalle": spark.table("bronze.stg_file_detalle_documentos").count(),
             "fact_gastos": spark.table("gold.fact_gastos").count(),
             "fact_gastos_presupuesto": spark.table("gold.fact_gastos_presupuesto").count()}
    assert verif["documentos_del_lote"] == 25_000 and verif["detalle_del_lote"] == 100_000, verif
    assert verif["bronce_documentos"] == 1_250_000 and verif["bronce_detalle"] == 5_000_000, verif
    assert verif["fact_gastos"] == 5_000_000 and verif["fact_gastos_presupuesto"] == 50_400, verif
    print("Incremental verificado:", verif)

# ---- Verificacion (solo lote inicial) -------------------------------------------------------------------------------
if LOTE in ESPERADOS and pendientes:
    esp = ESPERADOS[LOTE]
    verif = {"documentos": spark.table("bronze.stg_file_documentos").count(),
             "detalle_documentos": spark.table("bronze.stg_file_detalle_documentos").count(),
             "fact_gastos": spark.table("gold.fact_gastos").count(),
             "presupuestos": spark.table("bronze.stg_file_presupuestos").count(),
             "fact_gastos_presupuesto": spark.table("gold.fact_gastos_presupuesto").count()}
    assert verif["documentos"] == esp["documentos"], verif
    assert verif["detalle_documentos"] == esp["detalle_documentos"], verif
    assert verif["fact_gastos"] == esp["detalle_documentos"], verif
    assert verif["presupuestos"] == esp["presupuestos"] and verif["fact_gastos_presupuesto"] == esp["presupuestos"], verif
    print("Carga verificada:", verif)
