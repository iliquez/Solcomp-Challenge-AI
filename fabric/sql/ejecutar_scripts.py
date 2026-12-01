# Ejecuta, en orden, los scripts de fabric/sql/bronze (3.1, esquema bronze), fabric/sql/control (2.5, capa silver) y
# fabric/sql/ddl (2.7, capa gold) desde un notebook de Fabric.
#
# Uso: copiar las carpetas bronze/, control/ y ddl/ a Files/scripts/ del Lakehouse lh_gastos (por ejemplo con el explorador
# de OneLake) y ejecutar este archivo en un notebook PySpark con lh_gastos como Lakehouse predeterminado.
# Los archivos .sql se ejecutan con spark.sql (un comando por archivo) y los .py se ejecutan tal cual.
# Es idempotente: se puede volver a ejecutar sin cambiar nada.
#
# PARAMETRO (marcar esta celda como "parameter cell" en el notebook para poder pasarlo desde un pipeline):
USUARIO = ""    # usuario que queda en UsuarioCreacion; si esta vacio se usa trusted-service-user

import os
import re

BASE = "/lakehouse/default/Files/scripts"      # carpeta con bronze/, control/ y ddl/
CARPETAS = ["bronze", "control", "ddl"]        # orden: bronze, control (silver) y el modelo (gold)
REEMPLAZOS = {}                                # solo para pruebas, por ejemplo {"gold": "zz_gold", "silver": "zz_silver", "bronze": "zz_bronze"}

_usuario = (USUARIO or "").strip() or "trusted-service-user"


def _aplicar(texto):
    for original, nuevo in REEMPLAZOS.items():
        texto = re.sub(rf"\b{original}\b(?=\.\w)", nuevo, texto)                  # gold.tabla
        texto = re.sub(rf"(SCHEMA IF NOT EXISTS ){original}\b", rf"\1{nuevo}", texto)
        texto = texto.replace(f'SCHEMA = "{original}"', f'SCHEMA = "{nuevo}"')
    return texto.replace("{{usuario}}", _usuario.replace("'", "''"))


def _comandos_sql(texto):
    sin_comentarios = "\n".join(l for l in texto.splitlines() if not l.strip().startswith("--"))
    comandos, actual, en_texto = [], [], False
    for caracter in sin_comentarios:             # separa por ";" solo fuera de los textos entre comillas simples
        if caracter == "'":
            en_texto = not en_texto
        if caracter == ";" and not en_texto:
            comandos.append("".join(actual))
            actual = []
        else:
            actual.append(caracter)
    comandos.append("".join(actual))
    return [c.strip() for c in comandos if c.strip()]


for carpeta in CARPETAS:
    ruta = os.path.join(BASE, carpeta)
    for archivo in sorted(os.listdir(ruta)):
        if not archivo.endswith((".sql", ".py")):
            continue
        with open(os.path.join(ruta, archivo), encoding="utf-8") as f:
            texto = _aplicar(f.read())
        if archivo.endswith(".sql"):
            for comando in _comandos_sql(texto):
                spark.sql(comando)
        else:
            exec(compile(texto, archivo, "exec"), {"spark": spark, "USUARIO": _usuario})
        print(f"OK  {carpeta}/{archivo}")
