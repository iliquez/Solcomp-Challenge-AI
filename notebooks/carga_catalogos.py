# Tarea 3.2 - Carga de catalogos (una vez): CSV de 01_inicial -> bronze.stg_file_* -> dimensiones de gold.
# Notebook PySpark de Fabric con lh_gastos como Lakehouse predeterminado. Requiere haber ejecutado fabric/sql/ (2.5, 2.7, 3.1).
#
# - Bronce: copia fiel de cada CSV (todo texto) + LoteId, FechaCarga y UsuarioCarga. Se sobrescribe: el catalogo se entrega una sola vez.
# - Oro: MERGE por llave de negocio. La llave sustituta (Sk) la genera IDENTITY: no se envia. Sin SCD2 (catalogos sin historial).
# - Idempotencia: si el SHA-256 del archivo ya tiene un lote Exitoso en silver.etl_lote, se omite. Repetir no cambia nada.
# - Rechazos: filas cuya llave de negocio no es un entero van a silver.dq_rechazos (CampoObligatorio) y no entran a la dimension.
# - Control: una fila en silver.etl_lote y otra en silver.etl_ejecucion por archivo, al terminar (Exitoso o Fallido).
#   shortcut: no se registra el estado EnCurso, solo el final; subir si el agente necesita ver cargas en vuelo.
import hashlib
import time
import uuid
from datetime import datetime
from decimal import Decimal

from delta.tables import DeltaTable
from pyspark.sql import functions as F

# PARAMETRO (celda "parameter cell"): usuario de UsuarioCarga/UsuarioCreacion; vacio = trusted-service-user.
USUARIO = ""
LOTE = "01_inicial"
RAIZ_LOCAL = "/lakehouse/default/Files/raw"   # para calcular el SHA-256
RAIZ_SPARK = "Files/raw"                       # para leer con Spark

_usuario = (USUARIO or "").strip() or "trusted-service-user"


def nombre_staging(origen, fuente):
    return f"stg_{origen}_{fuente}".lower()      # Spark guarda los nombres de tabla en minusculas: se usa snake_case


def sha256(ruta):
    h = hashlib.sha256()
    with open(ruta, "rb") as f:
        for bloque in iter(lambda: f.read(4 << 20), b""):
            h.update(bloque)
    return h.hexdigest()


def proy_articulos(s):
    fam = spark.table(f"bronze.{nombre_staging('file', 'familias')}").select(
        F.col("familia_id").alias("_fid"), F.col("nombre").alias("FamiliaNombre"))
    return (s.join(fam, s.familia_id == fam._fid, "left").select(
        F.col("articulo_id").cast("int").alias("ArticuloId"), F.col("codigo").alias("Codigo"),
        F.col("descripcion").alias("Descripcion"), F.col("unidad").alias("Unidad"),
        F.col("costo_referencia").cast("decimal(18,2)").alias("CostoReferencia"),
        F.col("familia_id").cast("int").alias("FamiliaId"), "FamiliaNombre"))


# (fuente, llave de origen, dimension, llave de negocio de la dimension, proyeccion a las columnas de la dimension)
# familias va primero: no tiene dimension propia, solo alimenta FamiliaNombre de dim_articulo.
CATALOGOS = [
    ("familias", "familia_id", None, None, None),
    ("sucursales", "sucursal_id", "dim_sucursal", "SucursalId", lambda s: s.select(
        F.col("sucursal_id").cast("int").alias("SucursalId"), F.col("nombre").alias("Nombre"),
        F.col("departamento").alias("Departamento"), F.col("region").alias("Region"),
        F.col("pais").alias("Pais"), F.col("moneda").alias("Moneda"))),
    ("operadores", "operador_id", "dim_operador", "OperadorId", lambda s: s.select(
        F.col("operador_id").cast("int").alias("OperadorId"), F.col("nombre").alias("Nombre"),
        F.col("cargo").alias("Cargo"), F.col("sucursal_id").cast("int").alias("SucursalIdOrigen"))),
    ("terceros", "tercero_id", "dim_tercero", "TerceroId", lambda s: s.select(
        F.col("tercero_id").cast("int").alias("TerceroId"), F.col("nombre").alias("Nombre"),
        F.col("segmento").alias("Segmento"), F.col("municipio").alias("Municipio"),
        F.col("plazo_dias").cast("int").alias("PlazoDias"))),
    ("articulos", "articulo_id", "dim_articulo", "ArticuloId", proy_articulos),
]
# Miembros esperados con el -1 (docs/arquitectura/dimensiones.md)
ESPERADOS = {"dim_sucursal": 13, "dim_operador": 121, "dim_tercero": 2001, "dim_articulo": 121}


def registrar(lote_id, archivo, sha, filas, cargadas, rechazadas, estado, inicio, error=None):
    fin, ahora = datetime.now(), datetime.now()
    seg = Decimal(str(round((fin - inicio).total_seconds(), 3)))
    spark.createDataFrame([(lote_id, archivo, sha, "Inicial", filas, cargadas, rechazadas, None, estado, inicio, fin, _usuario, ahora)],
        "LoteId string, Archivo string, Sha256 string, TipoLote string, FilasLeidas bigint, FilasCargadas bigint, "
        "FilasRechazadas bigint, WatermarkFechaActualizacion timestamp, Estado string, FechaInicio timestamp, "
        "FechaFin timestamp, UsuarioCreacion string, FechaCreacion timestamp"
    ).write.format("delta").mode("append").saveAsTable("silver.etl_lote")
    spark.createDataFrame([(str(uuid.uuid4()), lote_id, "CargaCatalogos", estado, inicio, fin, seg, filas, error, _usuario, ahora)],
        "EjecucionId string, LoteId string, Proceso string, Estado string, FechaInicio timestamp, FechaFin timestamp, "
        "DuracionSegundos decimal(18,3), FilasProcesadas bigint, MensajeError string, UsuarioCreacion string, FechaCreacion timestamp"
    ).write.format("delta").mode("append").saveAsTable("silver.etl_ejecucion")


for fuente, src_clave, dim, clave, proy in CATALOGOS:
    archivo = f"{LOTE}/{fuente}.csv"
    sha = sha256(f"{RAIZ_LOCAL}/{archivo}")
    if spark.table("silver.etl_lote").filter((F.col("Sha256") == sha) & (F.col("Estado") == "Exitoso")).limit(1).count():
        print(f"OMITIDO  {archivo}: ya cargado (mismo SHA-256)")
        continue
    lote_id, inicio = str(uuid.uuid4()), datetime.now()
    filas = cargadas = rechazadas = 0
    try:
        stg = (spark.read.option("header", True).csv(f"{RAIZ_SPARK}/{archivo}")          # sin inferSchema: todo texto
               .withColumn("LoteId", F.lit(lote_id)).withColumn("FechaCarga", F.current_timestamp())
               .withColumn("UsuarioCarga", F.lit(_usuario)))
        (stg.write.format("delta").mode("overwrite").option("overwriteSchema", True)
            .saveAsTable(f"bronze.{nombre_staging('file', fuente)}"))
        stg = spark.table(f"bronze.{nombre_staging('file', fuente)}")
        filas = stg.count()
        if dim:
            malas = stg.filter(F.col(src_clave).cast("int").isNull())
            rechazadas = malas.count()
            if rechazadas:
                (malas.select(F.expr("uuid()").alias("RechazoId"), F.lit(lote_id).alias("LoteId"), F.lit(fuente).alias("TablaOrigen"),
                              F.concat(F.lit(f"{src_clave}="), F.col(src_clave)).alias("LlaveNatural"),
                              F.lit("CampoObligatorio").alias("ReglaIncumplida"),
                              F.lit("La llave de negocio no es un entero").alias("Motivo"),
                              F.to_json(F.struct(*[c for c in stg.columns if c not in ("LoteId", "FechaCarga", "UsuarioCarga")])).alias("RegistroOriginal"),
                              F.lit(_usuario).alias("UsuarioCreacion"), F.current_timestamp().alias("FechaCreacion"))
                 .write.format("delta").mode("append").saveAsTable("silver.dq_rechazos"))
            buenas = proy(stg.filter(F.col(src_clave).cast("int").isNotNull()))
            cols = buenas.columns
            (DeltaTable.forName(spark, f"gold.{dim}").alias("t")
                .merge(buenas.alias("s"), f"t.{clave} = s.{clave}")
                .whenMatchedUpdate(set={c: F.col(f"s.{c}") for c in cols if c != clave})
                .whenNotMatchedInsert(values={**{c: F.col(f"s.{c}") for c in cols},
                                              "UsuarioCreacion": F.lit(_usuario), "FechaCreacion": F.current_timestamp()})
                .execute())
            cargadas = filas - rechazadas
        else:
            cargadas = filas
        registrar(lote_id, archivo, sha, filas, cargadas, rechazadas, "Exitoso", inicio)
        print(f"OK       {archivo}: {filas} leidas, {cargadas} cargadas, {rechazadas} rechazadas")
    except Exception as e:
        registrar(lote_id, archivo, sha, filas, cargadas, rechazadas, "Fallido", inicio, str(e)[:2000])
        raise

for dim, esperado in ESPERADOS.items():
    n = spark.table(f"gold.{dim}").count()
    assert n == esperado, f"{dim}: {n} filas, se esperaban {esperado}"
print("Dimensiones verificadas:", ESPERADOS)
