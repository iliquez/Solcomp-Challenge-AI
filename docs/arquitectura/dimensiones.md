# Tarea 2.3: Las 7 dimensiones

Parte de [`grano-y-decisiones.md`](grano-y-decisiones.md). Cardinalidades según [`perfilado.md`](../contexto/perfilado.md). Reglas comunes:

- **Nombres.** Tablas en snake_case (`dim_sucursal`); columnas en PascalCase (`SucursalId`, `FechaCreacion`). En la columna "Origen", los archivos y columnas de la fuente conservan su nombre original (`sucursales.sucursal_id`).
- **Llave sustituta** `<Dimensión>Sk` (por ejemplo `SucursalSk`): `BIGINT` IDENTITY (inicio 1, incremento 1), generada al insertar. **Llave de negocio**: el identificador del origen (`SucursalId`), único por dimensión.
- **Controles** (R7): `UsuarioCreacion` = parámetro `USUARIO` del notebook (si viene vacío, `trusted-service-user`) y `FechaCreacion` = `current_timestamp()` al insertar la fila.
- **Miembro -1** "Desconocido" en todas las dimensiones excepto `dim_fecha`: `Sk` = -1, llave de negocio -1 (o `Desconocido` si es texto), atributos de texto `Desconocido` y numéricos en NULL (incluido `FamiliaId`).
- **Valores de dominio en PascalCase** (listas cortas y descriptivas): `Vigente`, `Anulado`, `Gasto`, `Desconocido`, `Lunes`, `Enero`, regiones, segmentos. La carga convierte el valor del origen (por ejemplo `VIGENTE`) antes de buscarlo. Los nombres propios, descripciones y códigos (`GAS-00001`, `GTQ`) se cargan tal cual.

## Cardinalidad esperada

| Dimensión | Miembros del origen | Con el -1 | Fuente de la cifra |
|---|---|---|---|
| `dim_sucursal` | 12 | 13 | sucursales: 12 filas |
| `dim_articulo` | 120 (10 familias) | 121 | artículos: 120; familias: 10 |
| `dim_operador` | 120 | 121 | operadores: 120 |
| `dim_tercero` | 2,000 | 2,001 | terceros: 2,000 |
| `dim_estado_documento` | 2 (Vigente, Anulado) | 3 | estados observados en `documentos` |
| `dim_tipo_documento` | 1 (Gasto) | 2 | `tipo` solo vale GASTO |
| `dim_fecha` | 1,096 días | 1,096 (sin -1) | 2024-01-01 a 2026-12-31 |

## dim_sucursal

| Columna | Tipo | Origen | Descripción |
|---|---|---|---|
| `SucursalSk` | BIGINT, no nulo | Generada (identity) | Llave sustituta |
| `SucursalId` | INT, no nulo | `sucursales.sucursal_id` | Llave de negocio |
| `Nombre` | STRING | `sucursales.nombre` | Nombre de la sucursal |
| `Departamento` | STRING | `sucursales.departamento` | Departamento (Guatemala, Escuintla, Quetzaltenango, Zacapa) |
| `Region` | STRING | `sucursales.region` | Región (Metropolitana, Occidente, Oriente, Sur) |
| `Pais` | STRING | `sucursales.pais` | País |
| `Moneda` | STRING | `sucursales.moneda` | Moneda (GTQ) |
| `UsuarioCreacion`, `FechaCreacion` | STRING, TIMESTAMP | Generadas | Controles |

## dim_articulo (la familia es un campo descriptivo)

| Columna | Tipo | Origen | Descripción |
|---|---|---|---|
| `ArticuloSk` | BIGINT, no nulo | Generada (identity) | Llave sustituta |
| `ArticuloId` | INT, no nulo | `articulos.articulo_id` | Llave de negocio |
| `Codigo` | STRING | `articulos.codigo` | Código (GAS-00001) |
| `Descripcion` | STRING | `articulos.descripcion` | Concepto de gasto |
| `Unidad` | STRING | `articulos.unidad` | Unidad de medida |
| `CostoReferencia` | DECIMAL(18,2) | `articulos.costo_referencia` | Costo unitario de referencia en GTQ |
| `FamiliaId` | INT | `articulos.familia_id` | Identificador de la familia en el origen (descriptivo; no es llave del modelo); NULL si no viene |
| `FamiliaNombre` | STRING | `familias.nombre` (por `familia_id`) | Nombre de la familia |
| `UsuarioCreacion`, `FechaCreacion` | STRING, TIMESTAMP | Generadas | Controles |

## dim_operador

| Columna | Tipo | Origen | Descripción |
|---|---|---|---|
| `OperadorSk` | BIGINT, no nulo | Generada (identity) | Llave sustituta |
| `OperadorId` | INT, no nulo | `operadores.operador_id` | Llave de negocio |
| `Nombre` | STRING | `operadores.nombre` | Nombre del operador |
| `Cargo` | STRING | `operadores.cargo` | Cargo (en el paquete, todos "Solicitante") |
| `SucursalIdOrigen` | INT | `operadores.sucursal_id` | Sucursal del operador en el origen (descriptivo; no es llave del modelo) |
| `UsuarioCreacion`, `FechaCreacion` | STRING, TIMESTAMP | Generadas | Controles |

## dim_tercero

| Columna | Tipo | Origen | Descripción |
|---|---|---|---|
| `TerceroSk` | BIGINT, no nulo | Generada (identity) | Llave sustituta |
| `TerceroId` | INT, no nulo | `terceros.tercero_id` | Llave de negocio |
| `Nombre` | STRING | `terceros.nombre` | Nombre del proveedor |
| `Segmento` | STRING | `terceros.segmento` | Corporativo (286), Mediano (724) o Pequeno (990) |
| `Municipio` | STRING | `terceros.municipio` | Municipio |
| `PlazoDias` | INT | `terceros.plazo_dias` | Plazo de crédito: 15, 30, 45 o 60 días |
| `UsuarioCreacion`, `FechaCreacion` | STRING, TIMESTAMP | Generadas | Controles |

## dim_estado_documento

| Columna | Tipo | Origen | Descripción |
|---|---|---|---|
| `EstadoDocumentoSk` | BIGINT, no nulo | Generada (identity) | Llave sustituta |
| `EstadoCodigo` | STRING, no nulo | `documentos.estado` | Llave de negocio, en PascalCase. Valores reales: `Vigente`, `Anulado` (y `Desconocido` en el -1) |
| `Nombre` | STRING | Derivada de `documentos.estado` | Texto legible: Vigente, Anulado, Desconocido |
| `CuentaEnMetricas` | BOOLEAN, no nulo | Regla R9 sobre `documentos.estado` | Verdadero solo para Vigente; falso para Anulado y Desconocido |
| `UsuarioCreacion`, `FechaCreacion` | STRING, TIMESTAMP | Generadas | Controles |

## dim_tipo_documento

| Columna | Tipo | Origen | Descripción |
|---|---|---|---|
| `TipoDocumentoSk` | BIGINT, no nulo | Generada (identity) | Llave sustituta |
| `TipoCodigo` | STRING, no nulo | `documentos.tipo` | Llave de negocio, en PascalCase. Valor real: `Gasto` (y `Desconocido` en el -1) |
| `Nombre` | STRING | Derivada de `documentos.tipo` | Texto legible: Gasto, Desconocido |
| `UsuarioCreacion`, `FechaCreacion` | STRING, TIMESTAMP | Generadas | Controles |

## dim_fecha

Calendario de 2024-01-01 a 2026-12-31 (1,096 días). Cubre `documentos.fecha_documento` (2024-01-01 a 2026-11-05) y `presupuestos.periodo` (hasta 2026-11-01). La llave es la propia fecha (R8, y así se llama la columna: `Fecha`): no hay llave sustituta ni miembro -1. Solo `FechaDocumento` y `FechaPresupuesto` de los hechos se relacionan con ella.

| Columna | Tipo | Origen | Descripción |
|---|---|---|---|
| `Fecha` | DATE, no nulo | Calendario generado | Llave: la fecha |
| `Anio` | INT | Calculada de `Fecha` | Año |
| `Mes` | INT | Calculada de `Fecha` | Mes (1 a 12) |
| `DiaSemana` | INT | Calculada de `Fecha` | Día de la semana ISO (1 = lunes ... 7 = domingo) |
| `NombreDiaSemana` | STRING | Calculada de `DiaSemana` | Nombre del día (Lunes ... Domingo) |
| `SemanaAnio` | INT | Calculada de `Fecha` | Semana ISO del año |
| `NombreMes` | STRING | Calculada de `Mes` | Nombre del mes (Enero ... Diciembre) |
| `NombreMesCorto` | STRING | Calculada de `Mes` | Nombre corto del mes (Ene, Feb, ...) |
| `Trimestre` | INT | Calculada de `Fecha` | Trimestre (1 a 4) |
| `AnioMes` | STRING | Calculada de `Fecha` | Año-mes `AAAA-MM`; coincide con `presupuestos.periodo` |
| `UsuarioCreacion`, `FechaCreacion` | STRING, TIMESTAMP | Generadas | Controles |
