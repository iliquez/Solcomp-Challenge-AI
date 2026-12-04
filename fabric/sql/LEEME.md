# Scripts del Lakehouse lh_gastos

Scripts idempotentes de las tareas 2.5 (tablas de control, capa **silver**) y 2.7 (modelo dimensional, capa **gold**). Se pueden ejecutar de principio a fin en un Lakehouse vacío y volver a ejecutar sin cambiar nada.

**Convenciones:** tablas en snake_case, columnas en PascalCase, llaves sustitutas con sufijo `Sk` (`SucursalSk`), valores de dominio en PascalCase (`Vigente`, `Exitoso`), tipos de llave `BIGINT`.

## Orden de ejecución

| Carpeta | Archivo | Qué hace |
|---|---|---|
| `bronze/` | `00_esquema_bronze.sql` | Crea el esquema `bronze` (staging); sus tablas `stg_<origen>_<fuente>` las crea la carga. Ver [`capas-y-nomenclatura.md`](../../docs/arquitectura/capas-y-nomenclatura.md) |
| `control/` | `00_esquema_silver.sql` | Crea el esquema `silver` |
| | `01_etl_lote.sql`, `02_etl_ejecucion.sql`, `03_dq_rechazos.sql` | Crean las tablas de control en `silver` (Spark SQL) |
| `ddl/` | `00_esquema_gold.sql` | Crea el esquema `gold` |
| | `01_dimensiones.py` | Crea las 7 dimensiones con llaves IDENTITY (PySpark; ver abajo) |
| | `02_fact_gastos.sql`, `03_fact_gastos_presupuesto.sql` | Crean los dos hechos (Spark SQL) |
| | `04_miembros_desconocido_y_listas_cortas.py` | Inserta el miembro -1 de cada dimensión y los valores Vigente, Anulado y Gasto |
| | `05_dim_fecha.sql` | Genera `dim_fecha` (2024-01-01 a 2026-12-31) |

Los controles de calidad de la tarea 3.5 (T-SQL, solo lectura) están en [`calidad/`](calidad/LEEME.md) y no forman parte de este orden: se ejecutan después de cada carga con `scripts/ejecutar_calidad.ps1`.

**Cómo ejecutarlos:** copiar `bronze/`, `control/` y `ddl/` a `Files/scripts/` del Lakehouse y ejecutar [`ejecutar_scripts.py`](ejecutar_scripts.py) en un notebook PySpark con `lh_gastos` como Lakehouse predeterminado. Los `.sql` llevan un solo comando cada uno; también se pueden pegar uno a uno en celdas `%%sql` (en `05_dim_fecha.sql`, reemplazar antes `{{usuario}}`).

**Parámetro `USUARIO`:** es la primera variable de `ejecutar_scripts.py` (marcar la celda como "parameter cell"). Define el valor de `UsuarioCreacion`; si queda vacío se usa `trusted-service-user`. Las cargas deben usar el mismo parámetro para `UsuarioCarga`.

## Lo que se verificó en Fabric (Runtime 2.0, 2026-11-30)

Se ejecutó todo en esquemas temporales de un Lakehouse (ya borrados):

- **Lakehouse vacío, de principio a fin:** sin errores. Quedan 12 tablas: 7 dimensiones y 2 hechos en `gold`, 3 de control en `silver`. `dim_fecha` tiene 1,096 días; cada dimensión (salvo fecha) tiene su miembro -1; estado tiene 3 miembros (-1, Vigente, Anulado) y tipo tiene 2 (-1, Gasto).
- **Segunda ejecución** (con otro valor de `USUARIO`): no cambia nada. El contenido de las 12 tablas es idéntico y no se crea ninguna versión nueva de Delta.
- **Parámetro de usuario:** vacío deja `trusted-service-user` en todas las filas semilla (incluida `dim_fecha`); con un valor (`gerson.prueba`) deja ese valor.
- **Nombres y valores:** las columnas salen en PascalCase y los valores de dominio en PascalCase (`Vigente`, `Lunes`, `Noviembre`).
- **Inserciones de prueba:** una fila en cada tabla de control y en los dos hechos (con llaves -1 y fecha NULL) se acepta.
- **Restricciones** (probado el 2026-11-26): `NOT NULL` y `CHECK` se cumplen; `PRIMARY KEY` y `FOREIGN KEY` las rechaza Fabric.

## Llaves sustitutas: IDENTITY en Delta

- Existen en Fabric solo desde Runtime 2.0, solo con tipo `BIGINT` y solo se crean con la API `DeltaTableBuilder` (Spark SQL `CREATE TABLE` no admite la sintaxis). Por eso las dimensiones están en un `.py` y no en `.sql`. Fuente: [Generated columns for Delta tables](https://learn.microsoft.com/en-us/fabric/data-engineering/delta-lake-generated-columns).
- Son "BY DEFAULT": se generan solas al insertar, pero permiten escribir el valor explícito -1 del miembro "Desconocido". Las cargas no deben enviar la llave.
- Los valores son únicos y crecientes, no contiguos (se observaron huecos con `MERGE`).
- Las tablas de control no usan IDENTITY: sus identificadores son UUID (`uuid()`) generados por el proceso, para poder crearlas solo con Spark SQL.

## Restricciones en un Lakehouse

| Restricción | Resultado | Uso en este modelo |
|---|---|---|
| `NOT NULL` | Se cumple (una fila con llave nula se rechaza) | Activa en llaves, métricas e identificadores |
| `CHECK` | Se acepta y se cumple | No se usa todavía; disponible para reglas simples |
| `PRIMARY KEY` | **Rechazada** (error interno de Spark) | Solo informativa: la unicidad la garantizan el `MERGE` por llave natural y los controles de calidad (tarea 3.5) |
| `FOREIGN KEY` | **Rechazada** (error interno de Spark) | Solo informativa: las relaciones están en `docs/arquitectura/modelo-estrella.md`; los huérfanos los detectan los controles de calidad |
