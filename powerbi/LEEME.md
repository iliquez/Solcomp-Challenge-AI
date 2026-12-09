# Modelo semántico Control de Gastos (tarea 5.1)

Responsable: Antonio Lagunas · Fase 5. Modelo en **Direct Lake** sobre la capa gold del Lakehouse `lh_gastos` (workspace "Control de Gastos"), sin copiar datos: lee las tablas Delta de `gold`. Definición en TMDL, en [`Control de Gastos.SemanticModel/definition`](Control%20de%20Gastos.SemanticModel/definition).

## Estado

Creado con el servidor MCP de modelado de Power BI y exportado a TMDL. **Publicado el 2026-12-08** en el workspace "Control de Gastos" como el modelo semántico `Control de Gastos` (id `857014fa-c69c-4935-8915-9b1738d7fd4b`) y **validado contra los datos** (ver abajo). Las medidas (tarea 5.2, más 9 de la 5.4) están en [`medidas.md`](medidas.md). El reporte (5.3 y 5.4) está en `Control de Gastos.Report`.

## Validación contra la línea base (consultas DAX sobre el modelo publicado)

Tras el primer refresco completo, las cifras del modelo coinciden con la carga inicial más el incremental ([3.6](../evidence/resultados_pruebas/3.6-metricas-de-referencia.md), [4.1](../evidence/resultados_pruebas/4.1-carga-incremental.md)):

| Comprobación | Modelo | Esperado |
|---|---|---|
| Filas de Gastos / Presupuesto | 5,000,000 / 50,400 | 5,000,000 / 50,400 |
| Documentos distintos | 1,250,000 | 1,250,000 |
| Base neta total / vigente / anulada (GTQ) | 5,523,130,641.81 / 5,413,189,973.23 / 109,940,668.58 | Iguales |
| Huella (suma de `LineaId`) | 12,500,002,500,000 | 12,500,002,500,000 |
| Gasto vigente por año 2024 / 2025 / 2026 | 1,783,826,838.80 / 1,881,861,721.35 / 1,747,501,413.08 | Iguales (2026 = 1,621,593,250.63 inicial + 125,908,162.45 incremental) |
| Presupuesto por año 2024 / 2025 / 2026 | 137,970,972.00 / 275,941,944.00 / 378,983,556.00 | Iguales |
| Gasto vigente por región | Las cuatro suman 5,413,189,973.23 | Sin grupo vacío |

Las relaciones filtran bien (por año, región y estado) y no hay filas sin dimensión.

## Tablas

Nombres de negocio (sin `fact_`, `dim_` ni `snake_case`), como piden las guías de modelado. Entre paréntesis, la tabla de origen.

| Tabla del modelo | Origen en gold | Filas | Para qué |
|---|---|---|---|
| Gastos | `fact_gastos` | 5,000,000 | Una fila por línea de documento; incluye vigentes y anulados |
| Presupuesto | `fact_gastos_presupuesto` | 50,400 | Presupuesto mensual por sucursal y artículo (35 meses) |
| Fecha | `dim_fecha` | 1,096 | Calendario diario; marcada como tabla de fechas |
| Sucursal | `dim_sucursal` | 13 | Sucursal, departamento y región |
| Artículo | `dim_articulo` | 121 | Artículo y familia |
| Operador | `dim_operador` | 121 | Quien registra el documento |
| Proveedor | `dim_tercero` | 2,001 | Tercero que factura, con segmento y municipio |
| Estado del documento | `dim_estado_documento` | 3 | Vigente o Anulado (más Desconocido) |
| Tipo de documento | `dim_tipo_documento` | 2 | Gasto (más Desconocido) |
| Medidas | Calculada con DAX, sin origen en gold | 1 (vacía) | Agrupa las 30 medidas en carpetas; no se relaciona con nada |

## Relaciones

Las 10 son de muchos a uno, activas y con filtro en un solo sentido (de la dimensión al hecho). Las llaves son las sustitutas `...Sk` de gold, enteras.

| Hecho | Columna del hecho | Dimensión |
|---|---|---|
| Gastos | Fecha del documento | Fecha |
| Gastos | `SucursalSk`, `ArticuloSk`, `OperadorSk`, `TerceroSk`, `EstadoDocumentoSk` y `TipoDocumentoSk` | Sucursal, Artículo, Operador, Proveedor, Estado del documento, Tipo de documento |
| Presupuesto | Fecha del presupuesto | Fecha |
| Presupuesto | `SucursalSk` y `ArticuloSk` | Sucursal y Artículo |

Sucursal, Artículo y Fecha son dimensiones compartidas por los dos hechos: un segmentador de sucursal filtra gasto y presupuesto a la vez. Gastos y Presupuesto no se relacionan entre sí; para compararlos hay que agregar cada uno por sucursal, artículo y mes dentro de las medidas (5.2).

## Decisiones

- **Direct Lake sobre OneLake**, con la expresión `DirectLake - Control de Gastos` (conector `AzureStorage.DataLake`) y particiones de entidad sobre el esquema `gold`.
- **Llaves y códigos con su nombre original y ocultos:** las llaves sustitutas (`SucursalSk`, `ArticuloSk`, `OperadorSk`, `TerceroSk`, `EstadoDocumentoSk`, `TipoDocumentoSk`), los identificadores (`SucursalId`, `ArticuloId`, `FamiliaId`, `OperadorId`, `SucursalIdOrigen`, `TerceroId`, `DocumentoId`, `LineaId`) y los códigos de negocio (`Codigo`, `EstadoCodigo`, `TipoCodigo`) conservan el nombre de gold en todas las tablas, para que se reconozcan al rastrear el origen, y están ocultos.
- **Otras columnas ocultas:** las que van a agregar las medidas (base neta, impuesto, total de línea, cantidad, precio, descuento, importe del presupuesto) y las fechas de relación (fecha del documento y fecha del presupuesto). Los usuarios verán solo atributos de las dimensiones y, cuando existan, las medidas. El modelo desalienta las medidas implícitas.
- **Visible en Fecha:** `Número de día de la semana`, además del nombre del día que ordena.
- **Fuera del modelo** (columnas de control de gold): usuario y fecha de creación o carga, fecha de actualización y fecha de vencimiento. No se necesitan para las preguntas de negocio.
- **Importes como decimal** (nunca punto flotante), igual que en gold.
- **Total del documento:** no existe en gold ni en el modelo; se calcula en las medidas sumando el total de línea por documento (5.2).
- **Vigentes:** el filtro de negocio se apoya en la columna `Cuenta en métricas` de Estado del documento.
- **Noviembre 2026:** el presupuesto trae el mes completo y el gasto solo 5 días; el criterio está en [`docs/arquitectura/criterio-noviembre.md`](../docs/arquitectura/criterio-noviembre.md) y se implementa en las medidas.

## Reporte

[`Control de Gastos.Report`](Control%20de%20Gastos.Report) y [`Control de Gastos.pbip`](Control%20de%20Gastos.pbip): reporte delgado ligado al modelo publicado, con la página 1 "Desviaciones del presupuesto" (tarea 5.3) y la página 2 "Proveedores y cambio tras el incremental" (tarea 5.4), publicado en el workspace con el id `40e3c91a-074e-4d7d-98ec-38d1573a9595`. Detalle y capturas en [`5.3-pagina-1-tablero.md`](../evidence/resultados_pruebas/5.3-pagina-1-tablero.md) y [`5.4-pagina-2-tablero.md`](../evidence/resultados_pruebas/5.4-pagina-2-tablero.md). Los indicadores se verifican con `scripts/verificar_tablero.ps1` (página 1) y `scripts/verificar_tablero.ps1 -Pagina 2` (consultas DAX en [`verificacion/`](verificacion) contra un cálculo independiente en SQL; ver [5.5](../evidence/resultados_pruebas/5.5-verificacion-tablero.md) y 5.4). Falta la interacción (5.6).

## Cómo abrirlo

Con Power BI Desktop, abrir la carpeta del modelo como proyecto (o conectar el servidor MCP de modelado a `Control de Gastos.SemanticModel/definition`). Para publicarlo se usa la API de Fabric con las partes de `definition/`, en el workspace "Control de Gastos".

## Prompt

> Sí, empecemos con la 5.1

Claude Code leyó la evidencia de la carga, el esquema real de gold y las guías de modelado, construyó el modelo con el servidor MCP de modelado, comprobó las 10 relaciones y lo exportó a TMDL.
