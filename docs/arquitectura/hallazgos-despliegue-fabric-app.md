# Hallazgos de despliegue: Fabric App "Control de Gastos" (agente D)

Fecha: 2026-12-09. Solo lectura; no se desplegó nada. Certeza: V = verificado con comando, D = documentado, I = inferido, X = desconocido.

| # | Pregunta | Respuesta | Fuente | Certeza |
|---|---|---|---|---|
| 1 | Qué crea `rayfin up` | Dry-run OK (exit 0, 3.9 s) en el workspace "Control de Gastos". Verifica capacidad usable; crea o reutiliza el item **"control-de-gastos" (tipo AppBackend, "Fabric data app")**; publica ajustes de runtime (auth=true, data=true); declara `@microsoft/rayfin-auth` y `rayfin-cli` 2.1.0; genera y aplica la configuración DAB; compila, empaqueta y despliega el contenido estático (hosting); guarda `rayfin/.deployments.json`. Pide confirmación antes de asignar capacidad (no hace falta: ya tiene). Nombre por defecto = `id` de `rayfin.yml`; cambiar con `--item-name`. Hosting: `staticHosting` con `assetAccess: protected`. El dry-run no lista permisos | `npx rayfin up --dry-run --workspace-id 2fab3dda-... --verbose` | V |
| 2a | Dónde vive la BD de la app | En un **child item "SQL Database"** (MSSQL) del AppBackend, aprovisionado por `rayfin up`; aparece como hijo de la app en el portal. En el portal es **solo lectura** (editor de consultas y cadena de conexión); el esquema solo cambia con `rayfin up` (cambios hechos en el portal se sobrescriben). La tabla de usuarios autenticados también está en esa BD | `npx rayfin docs get --id rayfin-guide:app-backend/index.md`; https://learn.microsoft.com/fabric/apps/share-app ("a managed Fabric app can have child services, including a SQL database in Fabric") | D |
| 2b | ¿SQL endpoint propio? | **No documentado** para el child. Documentado solo: abre el editor de consultas de Fabric y da cadena de conexión (es decir, se puede consultar por TDS con la cadena) | misma guía rayfin | X |
| 2c | ¿Puede un semantic model / Power BI leer sus tablas? | **No documentado.** Documentado: el conector `fabric-sqldatabase` existe, pero es para una SQL database en Fabric que NO sea hija de la app (`share-app` distingue "SQL databases in Fabric that aren't child items of the app"). La FAQ dice que no se puede apuntar la app a una BD existente. Los conectores de la app leen *hacia* la app; no hay doc de lectura *desde* Power BI. Lo único seguro: Power BI puede conectarse a SQL (cadena de conexión del hijo) por modo Import/DirectQuery con SQL Server connector, si el item la expone | https://learn.microsoft.com/fabric/apps/connectors, /faq, /share-app | X |
| 2d | Prueba más barata (tras el primer despliegue) | (1) En el portal abrir el child "SQL Database" y ver si tiene "SQL analytics endpoint" y "Mirrored/OneLake" en el menú. (2) `npx rayfin connector search --workspace-id 2fab3dda-... --type fabric-sqldatabase --json`: si lista el hijo, se puede usar como fuente. (3) En Power BI Desktop o el modelo, Obtener datos > SQL Server con la cadena de conexión del hijo, auth Entra, y leer la tabla `Observacion`. Si falla, plan B de D1 (Warehouse/SQL database propia con `fabric-warehouse`/`fabric-sqldatabase` de escritura) | n/a | I |
| 3 | Capacidad del workspace | `capacityId` = ab9c690f-8362-4450-8928-657af159296d, región West US, `licensingMode: Trial`. En `GET /v1/capacities`: **SKU FTL64, estado Active**, nombre `Trial-20261113T205039Z-...`. Fecha de expiración: la API no la devuelve. Si el nombre refleja el inicio (2026-11-13 20:50 UTC) y la prueba dura 60 días, vence ≈ **2027-01-12 (posterior al 2026-12-10, con ~33 días de margen)**. Tras vencer, los items no-Power BI quedan inactivos y se retienen 14 días. Confirmar en OneLake catalog > Govern > Capacities > Trial > "Days left". Nota: la capacidad `solcomp` (F2) está **Inactive**; no usarla | `az rest --resource https://api.fabric.microsoft.com --url .../v1/workspaces/2fab3dda-...` y `.../v1/capacities`; https://learn.microsoft.com/fabric/fundamentals/fabric-trial | V (SKU/estado), I (fecha) |
| 4a | Identidad del conector `delegated` | Cada persona que abre la app consulta `lh_gastos` con **sus propios permisos** (no los del dueño de la app). `rayfin.yml` ya declara `auth: delegated` en el conector `gastos` (fabric-sqlanalytics, solo lectura, itemId e2bb10f4-...). El default de los conectores SQL es `application` (identidad del dueño del item), así que `delegated` debe quedar explícito | https://learn.microsoft.com/fabric/apps/connectors#choose-the-source-identity; `rayfin\rayfin.yml` | D |
| 4b | Permisos por persona | (1) **Execute** sobre el item de la app (rol Contributor/Admin del workspace basta para editar/desplegar; usar la app requiere Execute). (2) **Read** sobre el lakehouse `lh_gastos` y acceso al SQL analytics endpoint; "Share" ofrece el endpoint pero no el lakehouse padre, que requiere Read aparte. (3) Si el endpoint está en modo "User's identity", aplican roles de OneLake security. Colaboradores del workspace ya cumplen (a verificar con cada persona). Licencia Fabric (Free) basta con capacidad de prueba/Fabric | /connectors, /share-app, /licensing | D |
| 4c | ¿La app conoce el usuario para el autor? | **Sí, parcialmente**: la sesión expone `id` y `email` (y claims personalizados de `rayfin.yml`), no el nombre para mostrar. Usar `email` como `autor`. Primer inicio de sesión aprovisiona al usuario automáticamente | https://learn.microsoft.com/fabric/apps/authentication ("Sessions and identity") | D |
| 5 | Comando de despliegue real | Ver abajo | `rayfin up --help` | V |

## Riesgos

1. **Power BI no leerá las observaciones** si el child SQL Database no se expone (2b/2c desconocidos): afecta la tarea 6.3. Mitigar con la prueba 2d justo después del primer despliegue.
2. **La BD se regenera desde el código**: no editar el esquema en el portal; `--force` solo si se acepta pérdida de datos. No usar `--force` con observaciones ya guardadas.
3. **Estado Inactive de `solcomp` (F2)** no afecta al workspace (usa la prueba), pero la prueba es la única capacidad: si vence se pierde la app. Margen ~33 días (inferido).
4. **Sesión de rayfin válida hasta ~17:27**: desplegar antes.
5. `delegated`: quien no tenga Read en `lh_gastos` verá la app pero sin datos de desviaciones.
6. Vista previa (CLI 2.1.0): `rayfin up` exige `services.auth.enabled: true` (ya lo está); email/contraseña no funciona desplegado (ya desactivado).
7. Aviso: el dry-run no valida el build; correr `npm run build:fabric` antes (el despliegue falla comúnmente por build ausente, según la FAQ).

## Comando para el despliegue real de prueba (no ejecutado)

```powershell
$env:Path="C:\Users\IsmaelLiquez\AppData\Local\nvm\v24.24.0;"+$env:Path
cd C:\solcomp\Solcomp-Challenge-AI\fabric\app\control-de-gastos
npx rayfin up --workspace-id 2fab3dda-136a-4701-92f1-c98355abb356 --item-name control-de-gastos --verbose
```
