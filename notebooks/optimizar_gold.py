# Compacta los archivos pequenos de las tablas de hechos del modelo (OPTIMIZE) y registra el antes y el despues.
# Se ejecuta en un notebook PySpark con lh_gastos como Lakehouse predeterminado (nb_optimizar en Fabric).
# Deja el resultado en Files/resultados/optimize.json. No cambia los datos: solo reorganiza los archivos Delta.
import json
import os
import time

TABLAS = ["gold.fact_gastos", "gold.fact_gastos_presupuesto"]
COLUMNA_HUELLA = {"gold.fact_gastos": "LineaId", "gold.fact_gastos_presupuesto": "SucursalSk"}


def detalle(t):
    d = spark.sql(f"DESCRIBE DETAIL {t}").collect()[0]
    return {"numFiles": d["numFiles"], "sizeInBytes": d["sizeInBytes"]}


def version(t):
    return spark.sql(f"DESCRIBE HISTORY {t} LIMIT 1").collect()[0]["version"]


def consulta(t):
    # Consulta de control: filas y huella (suma de una columna), con su tiempo
    ini = time.time()
    r = spark.sql(f"SELECT count(*) AS n, sum({COLUMNA_HUELLA[t]}) AS h FROM {t}").collect()[0]
    return {"filas": r["n"], "huella": str(r["h"]), "segundos": round(time.time() - ini, 2)}


res = {}
for t in TABLAS:
    antes, v0, q0 = detalle(t), version(t), consulta(t)
    ini = time.time()
    spark.sql(f"OPTIMIZE {t}")
    seg = round(time.time() - ini, 1)
    despues, v1, q1 = detalle(t), version(t), consulta(t)
    res[t] = {"antes": antes, "despues": despues, "optimize_segundos": seg,
              "version_antes": v0, "version_despues": v1, "consulta_antes": q0, "consulta_despues": q1}
    print(t, json.dumps(res[t], default=str))

os.makedirs("/lakehouse/default/Files/resultados", exist_ok=True)
with open("/lakehouse/default/Files/resultados/optimize.json", "w") as f:
    json.dump(res, f, default=str, indent=1)