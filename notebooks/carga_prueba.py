# Tarea 8.3 (prueba 5) y apoyo a la 8.4 - Carga aislada de un archivo de pruebas controladas.
# Notebook PySpark de Fabric con lh_gastos como Lakehouse predeterminado (en Fabric: nb_carga_prueba).
#
# Los archivos de 03_pruebas_controladas son copias alteradas de lineas de detalle_documentos y NO deben unirse a la carga
# valida (LEEME). Por eso este notebook, a diferencia de carga_inicial.py, nunca escribe en bronce ni en gold:
#   1. Registra un lote de tipo Prueba en silver.etl_lote y una ejecucion CargaPrueba en silver.etl_ejecucion (EnCurso).
#   2. Lee el archivo y valida que traiga las 10 columnas de detalle_documentos; si falta alguna, la carga FALLA a proposito
#      (el lote y la ejecucion quedan Fallido con su MensajeError), que es el caso R1 del agente de seguimiento.
#   3. Aplica las mismas reglas que la carga real: CampoObligatorio e ImporteInconsistente (reglas_calculo.validar_importes,
#      tarea 3.4), Duplicado (LineaId repetida en el archivo) y ReferenciaInexistente (articulo_id que no esta en
#      gold.dim_articulo). Lo que incumple va a silver.dq_rechazos (cuarentena), que es el caso R6 del agente.
#   4. Cierra el lote: FilasLeidas, FilasCargadas (= filas que pasaron las reglas; en una prueba no se escriben en gold) y
#      FilasRechazadas. Al final comprueba que gold.fact_gastos no cambio.
import hashlib
import uuid
from datetime import datetime
from decimal import Decimal

from delta.tables import DeltaTable
from pyspark.sql import Window
from pyspark.sql import functions as F

# PARAMETROS (celda "parameter cell")
USUARIO = ""
ARCHIVO = "raw/03_pruebas_controladas/importe_inconsistente.csv"   # ruta bajo Files/ del Lakehouse

REGLAS = "/lakehouse/default/Files/scripts/notebooks/reglas_calculo.py"
COLUMNAS = ["linea_id", "documento_id", "numero_linea", "articulo_id", "cantidad", "precio_unitario", "descuento_pct",
            "base_neta", "impuesto", "total_linea"]
_usuario = (USUARIO or "").strip() or "trusted-service-user"
_g = {}
exec(compile(open(REGLAS, encoding="utf-8").read(), "reglas_calculo.py", "exec"), _g)
validar_importes = _g["validar_importes"]

S_LOTE = ("LoteId string, Archivo string, Sha256 string, TipoLote string, FilasLeidas bigint, FilasCargadas bigint, "
          "FilasRechazadas bigint, WatermarkFechaActualizacion timestamp, Estado string, FechaInicio timestamp, "
          "FechaFin timestamp, UsuarioCreacion string, FechaCreacion timestamp")
S_EJEC = ("EjecucionId string, LoteId string, Proceso string, Estado string, FechaInicio timestamp, FechaFin timestamp, "
          "DuracionSegundos decimal(18,3), FilasProcesadas bigint, MensajeError string, UsuarioCreacion string, "
          "FechaCreacion timestamp")

# Foto de gold antes de la prueba (para demostrar que no cambia)
antes = spark.sql("SELECT COUNT(*) AS n, SUM(CAST(LineaId AS BIGINT)) AS h FROM gold.fact_gastos").first()

ruta_local = f"/lakehouse/default/Files/{ARCHIVO}"
h = hashlib.sha256()
with open(ruta_local, "rb") as fh:
    for bloque in iter(lambda: fh.read(1 << 20), b""):
        h.update(bloque)
sha = h.hexdigest()
archivo_rel = ARCHIVO.split("raw/", 1)[-1]

lote_id, ejec_id, ini = str(uuid.uuid4()), str(uuid.uuid4()), datetime.now()
spark.createDataFrame([(lote_id, archivo_rel, sha, "Prueba", None, None, None, None, "EnCurso", ini, None, _usuario, ini)],
                      S_LOTE).write.format("delta").mode("append").saveAsTable("silver.etl_lote")
spark.createDataFrame([(ejec_id, lote_id, "CargaPrueba", "EnCurso", ini, None, None, None, None, _usuario, ini)],
                      S_EJEC).write.format("delta").mode("append").saveAsTable("silver.etl_ejecucion")


def cerrar(estado, leidas, cargadas, rechazadas, error=None):
    seg = Decimal(str(round((datetime.now() - ini).total_seconds(), 3)))
    DeltaTable.forName(spark, "silver.etl_ejecucion").update(
        F.col("EjecucionId") == ejec_id,
        {"Estado": F.lit(estado), "FechaFin": F.current_timestamp(), "DuracionSegundos": F.lit(seg).cast("decimal(18,3)"),
         "FilasProcesadas": F.lit(leidas), "MensajeError": F.lit(error).cast("string")})
    DeltaTable.forName(spark, "silver.etl_lote").update(
        F.col("LoteId") == lote_id,
        {"Estado": F.lit(estado), "FechaFin": F.current_timestamp(), "FilasLeidas": F.lit(leidas),
         "FilasCargadas": F.lit(cargadas), "FilasRechazadas": F.lit(rechazadas)})


try:
    df = spark.read.option("header", True).option("inferSchema", False).csv(f"Files/{ARCHIVO}")
    faltan = [c for c in COLUMNAS if c not in df.columns]
    if faltan:
        raise ValueError(f"El archivo no tiene las columnas de detalle_documentos: faltan {', '.join(faltan)}")
    leidas = df.count()
    df = df.withColumn("_raw", F.to_json(F.struct(*[F.col(c) for c in COLUMNAS])))

    # Reglas de calidad, en el mismo orden de prioridad que la carga real
    v = validar_importes(df.withColumn("cantidad", F.when(F.trim("cantidad") == "", None).otherwise(F.col("cantidad"))))
    articulos = spark.table("gold.dim_articulo").select(F.col("ArticuloId").cast("string").alias("_art"))
    v = v.join(articulos, v.articulo_id == articulos._art, "left")
    w = Window.partitionBy("linea_id").orderBy(F.monotonically_increasing_id())
    v = v.withColumn("_n", F.row_number().over(w))
    v = v.withColumn("Regla", F.coalesce(
        F.col("ReglaIncumplida"),
        F.when(F.col("_n") > 1, F.lit("Duplicado")),
        F.when(F.col("_art").isNull(), F.lit("ReferenciaInexistente"))))
    v = v.withColumn("Motivo", F.when(F.col("Regla") == "CampoObligatorio", F.lit("Falta cantidad, precio_unitario o descuento_pct"))
                     .when(F.col("Regla") == "ImporteInconsistente", F.concat(
                         F.lit("Importes del origen (base "), F.col("base_neta"), F.lit(", impuesto "), F.col("impuesto"),
                         F.lit(", total "), F.col("total_linea"), F.lit(") distintos del calculo (base "), F.col("BaseNetaCalc"),
                         F.lit(", impuesto "), F.col("ImpuestoCalc"), F.lit(", total "), F.col("TotalLineaCalc"), F.lit(")")))
                     .when(F.col("Regla") == "Duplicado", F.lit("LineaId repetida en el archivo"))
                     .when(F.col("Regla") == "ReferenciaInexistente", F.concat(F.lit("articulo_id "), F.col("articulo_id"), F.lit(" no existe en dim_articulo"))))
    rech = v.filter(F.col("Regla").isNotNull())
    (rech.select(F.expr("uuid()").alias("RechazoId"), F.lit(lote_id).alias("LoteId"), F.lit("detalle_documentos").alias("TablaOrigen"),
                 F.concat(F.lit("linea_id="), F.col("linea_id")).alias("LlaveNatural"), F.col("Regla").alias("ReglaIncumplida"),
                 F.col("Motivo"), F.col("_raw").alias("RegistroOriginal"), F.lit(_usuario).alias("UsuarioCreacion"),
                 F.current_timestamp().alias("FechaCreacion"))
         .write.format("delta").mode("append").saveAsTable("silver.dq_rechazos"))
    rechazadas = rech.count()
    cerrar("Exitoso", leidas, leidas - rechazadas, rechazadas)
    print(f"PRUEBA   {archivo_rel}: {leidas} leidas, {rechazadas} en cuarentena, {leidas - rechazadas} validas (no se escriben en gold)")
except Exception as e:
    cerrar("Fallido", 0, 0, 0, str(e)[:2000])
    print(f"FALLIDO  {archivo_rel}: {e}")
    falla = str(e)
else:
    falla = None

despues = spark.sql("SELECT COUNT(*) AS n, SUM(CAST(LineaId AS BIGINT)) AS h FROM gold.fact_gastos").first()
assert (antes.n, antes.h) == (despues.n, despues.h), f"gold.fact_gastos cambio: {antes} -> {despues}"
print(f"INTEGRIDAD gold.fact_gastos sin cambios: {despues.n} filas, huella {despues.h}")
# El notebook termina sin error aunque la carga haya fallado a proposito: el fallo queda registrado en las tablas de
# control (Estado Fallido y MensajeError) para que lo detecte el agente de seguimiento.
