# Plan de implementación: Fabric App "Control de Gastos" (Fase 6)

Estado: **propuesta para validar. No se implementó nada.** Tareas de la hoja: 6.1 (decisión y diseño de la tabla), 6.2 (tabla y función para registrar y consultar), 6.4 (pruebas) y la entrega a Antonio para 6.3 (mostrar la observación junto a cada desviación en el tablero).

## 1. Qué construimos

Una app web dentro del workspace **Control de Gastos** que permite:

1. Ver la lista de **desviaciones** (gasto vigente contra presupuesto, por mes, sucursal y artículo) con filtros.
2. **Registrar** una observación sobre una desviación (texto, autor y fecha).
3. **Consultar** el historial de observaciones de cada desviación.

La observación se guarda **fuera de los CSV fuente**, y no se pierde al repetir las cargas. No incluye editar ni borrar observaciones, ni flujos de aprobación (el reto solo pide registrar y consultar).

## 2. Lo que verifiqué y lo que no

| Punto | Resultado | Fuente |
|---|---|---|
| Fabric Apps está construido sobre el SDK **Rayfin**; el CLI es `@microsoft/rayfin-cli` | Confirmado en la documentación | learn.microsoft.com/fabric/apps/ |
| El paquete npm está etiquetado `preview` (v2.1.0) | Confirmado con `npm view` | npm |
| **El CLI exige Node 20, 22 o 24; este equipo tiene Node 25.9** | **Incompatible: hay que usar Node 24** | `npm view` (campo `engines`) |
| `az login` ya está activo como `iliquez@solcomp.com` (token vigente hasta las 16:50 de hoy) | Confirmado | `az account show` |
| El workspace "Control de Gastos" es visible y tiene capacidad asignada | Confirmado; **no verifiqué el SKU ni si la prueba sigue activa** | API de Fabric |
| El conector al **Lakehouse es solo lectura** (SQL analytics endpoint); Warehouse y SQL database admiten crear, leer, actualizar y borrar | Confirmado en la documentación | /fabric/apps/connectors |
| Las entidades propias de la app se leen y escriben por GraphQL (`create`, `update`, `delete`, `upsert`) | Confirmado en la documentación | /fabric/apps/read-write-data-graphql |
| Se necesita capacidad Fabric o prueba activa; con Power BI Pro hay límites (PostgreSQL de 1 GB, sin funciones) | Confirmado | /fabric/apps/licensing |
| No hay claves compuestas; cada entidad lleva `id` UUID | Confirmado | /fabric/apps/faq |
| Dónde vive la base de datos propia de la app cuando hay capacidad, y si Power BI puede leerla | **No lo sé: se verifica en la etapa 0** | no aparece en lo que leí |
| Ni las páginas de creación, autenticación y precios, ni los pasos exactos de despliegue en capacidad de prueba | No las leí | pendiente |

## 3. Decisiones que necesito que valides

| # | Decisión | Opciones | Recomendación |
|---|---|---|---|
| D1 | **Dónde se guardan las observaciones** | A) Entidad propia de la app (GraphQL). B) Tabla en un Warehouse o SQL database de Fabric con conector de escritura | **A**, con una verificación en la etapa 0: si Power BI no puede leer esa base, pasamos a B. Importa para la 6.3 (que el tablero muestre la observación) |
| D2 | **Cómo la app lee las desviaciones** | Conector `fabric-sqlanalytics` (solo lectura) sobre `lh_gastos`, con una vista que une gasto vigente y presupuesto por mes, sucursal y artículo | **Esa**; la vista se crea en el endpoint SQL y no toca las tablas del modelo |
| D3 | **Identidad del conector** | `delegated` (cada persona usa sus propios permisos) o `application` (identidad de la app) | **`delegated`**: todos somos colaboradores del workspace y el autor de la observación sale de la sesión |
| D4 | **Noviembre parcial** | La app muestra noviembre con la misma marca de "mes parcial" que el tablero | Alinear con el criterio ya elegido en el tablero (por confirmar cuál es) |
| D5 | **Node** | Instalar Node 24 junto al 25 sin tocarlo (con `fnm`) | **fnm por usuario**, para no cambiar el Node de otros proyectos |
| D6 | **Voz de la interfaz** | El sistema de diseño pide hablarle **de vos** al usuario ("Registrá una observación") | Seguir el sistema de diseño |
| D7 | **Carpeta del proyecto** | `fabric/app/control-de-gastos/` | Esa |

## 4. Arquitectura

```
Persona (Microsoft Entra / SSO de Fabric)
        |
Fabric App "Control de Gastos"  (workspace Control de Gastos, SDK Rayfin)
   |-- Interfaz web (React, tema Solcomp)
   |-- Entidad Observacion ---- GraphQL ----> base de datos de la app   (escribe)
   '-- Conector fabric-sqlanalytics --------> lh_gastos: vista de desviaciones (solo lectura)
```

## 5. Modelo de la observación

| Campo | Tipo | Regla |
|---|---|---|
| `id` | UUID | Llave (la app no admite claves compuestas) |
| `periodo` | texto `AAAA-MM` | Obligatorio; debe existir en las desviaciones |
| `sucursalId` | entero | Obligatorio; llave de negocio, no la sustituta |
| `articuloId` | entero | Obligatorio; llave de negocio |
| `texto` | texto | Obligatorio, 1 a 1,000 caracteres |
| `autor` | texto | Lo toma la app de la sesión; no lo escribe la persona |
| `creadaEn` | fecha y hora | La pone la app |

Una desviación puede tener varias observaciones (historial). Se guarda la llave de negocio para que sobreviva a recargas del modelo.

## 6. Pantallas

1. **Desviaciones:** tabla ordenada por desviación absoluta, con filtros por mes, sucursal y artículo, marca de "mes parcial" y la cantidad de observaciones por fila.
2. **Detalle de la desviación:** gasto, presupuesto, desviación en quetzales y en porcentaje, historial de observaciones y un formulario para agregar una nueva.

## 7. Diseño (Solcomp Design System)

Tomado del `Solcomp Design System.zip` del repo (`README.md` y `tokens.json`); se convierte en `src/styles/solcomp-tokens.css`.

| Elemento | Regla |
|---|---|
| Colores corporativos (no se combinan con otros) | `#0A2240` azul oscuro, `#00A7E0` celeste, `#B3E9F2` celeste claro, `#3EB667` verde |
| Uso | Azul oscuro para titulares y texto; celeste para acción y acento; verde para confirmación. Máximo dos fondos |
| Contraste | Celeste y verde sobre blanco quedan bajo 3:1: solo como texto grande o semibold grande, nunca en cuerpo chico |
| Tipografía | Poppins (sustituta vigente de MADE TOMMY), 800 en titulares, 400 en cuerpo, empaquetada en la app (`@fontsource/poppins`) para no depender de una CDN |
| Forma | Radios generosos (12 a 28 px), botones en forma de píldora, bordes de 1 a 1.5 px, sombras suaves azuladas |
| Firma visual | Conector círculo–línea–círculo arriba a la izquierda, logotipo oficial con su subtítulo |
| Estados | Foco con anillo celeste de 2 px; transición de 160 ms; sin rebotes |
| Texto | Títulos en minúsculas con la primera mayúscula, sin emoji, "Solcomp" siempre así escrito |

## 8. Etapas

| Etapa | Qué se hace | Entregable | Hoja |
|---|---|---|---|
| 0. Preparación | Instalar Node 24 y el CLI; `npx rayfin login`; crear la app base "Control de Gastos" en el workspace con la plantilla `blankapp`; probar `rayfin dev` y un despliegue de prueba; verificar el conector a `lh_gastos` y dónde vive la base de la app (D1) | Nota de resultados | 6.1 |
| 1. Decisión y diseño | Cerrar D1 a D7 y la tabla de observaciones | `docs/arquitectura/decision-app-observaciones.md` | 6.1 |
| 2. Datos y función | Vista de desviaciones, entidad `Observacion`, registrar y consultar con validaciones | `fabric/app/control-de-gastos/` | 6.2 |
| 3. Interfaz y tema | Dos pantallas con el tema Solcomp | Código de la app | 6.2 |
| 4. Pruebas | Registrar, consultar, comprobar que persiste tras recargar y tras repetir una carga, y que no está en los CSV | `evidence/resultados_pruebas/6.4-pruebas-observaciones.md` | 6.4 |
| 5. Entrega | Despliegue en el workspace, instrucciones en el LEEME y aviso a Antonio con la forma de leer las observaciones desde el tablero | App publicada | 6.3 (Antonio) |

Cada etapa es un commit propio y deja evidencia en `evidence/`.

## 9. Riesgos

| Riesgo | Qué hacemos |
|---|---|
| **Es una vista previa y el cierre es el 10-dic.** La hoja asigna 1.5 h a 6.1 y 6.2; una app completa probablemente exige más | Etapa 0 corta y con criterio de salida: si el despliegue base no funciona hoy, usamos la alternativa de la sección 10 |
| Node 25 incompatible | Node 24 por usuario con `fnm` |
| La capacidad de prueba puede vencer antes del cierre | Confirmar fecha y SKU del workspace antes de empezar |
| Power BI no lee la base de la app | Plan B de D1: Warehouse o SQL database con conector de escritura |
| La vista en el endpoint SQL no refleja cambios del modelo | Crearla con T-SQL en el endpoint y documentarla en `fabric/sql/` |

## 10. Alternativa si la vista previa falla

Un notebook de Fabric con la función de registrar y consultar sobre una tabla Delta propia de observaciones en el Lakehouse (lo que el plan original de la Fase 6 contemplaba). Cumple el requisito, pero la interfaz es menos amigable que una app.

## 11. Lo que necesito de vos para empezar

- Aprobar o ajustar D1 a D7.
- Confirmar que `iliquez@solcomp.com` es tu cuenta principal de Solcomp (el `az login` ya está hecho con ella) o decirme cuál usar.
- Autorizar instalar `fnm` y Node 24 por usuario, y el CLI `@microsoft/rayfin-cli`, que instalaré en la etapa 0 una vez aprobado el plan.
