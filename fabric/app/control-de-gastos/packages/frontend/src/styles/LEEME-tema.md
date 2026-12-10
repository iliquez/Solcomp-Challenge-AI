# Tema Solcomp (guia corta)

Todo sale de `solcomp-tokens.css` (variables `--sc-*`, mapeadas a `primary`, `ring`, `border`, `radius`, fuentes de shadcn/tailwind). Temas claro/oscuro/sistema: `use-theme.ts` fija `data-theme` (y `.dark`) en `<html>`, guarda `sc-theme` en localStorage; los tokens semanticos `--sc-bg/surface/surface-2/border/text/text-muted/accent/accent-ink/accent-soft/on-accent/ok/danger/focus/shadow` cambian por tema y estan mapeados a shadcn. Usa siempre `--sc-*`, no hex.

**Colores corporativos (no se alteran ni se mezclan):** azul oscuro `#0A2240`, celeste `#00A7E0`, celeste claro `#B3E9F2`, verde `#3EB667`. Neutros `--sc-gris-*` solo para UI. Tintes: `--sc-celeste-tinte`, `--sc-verde-tinte`, `--sc-azul-tinte`. Maximo dos fondos (blanco y azul oscuro).

**Reglas:** Poppins (empaquetada; 800 titulares con -0.02em, 400 cuerpo con interlinea 1.5, 300 apoyo). Radios 12/18/22/28, pill en botones y badges. Bordes 1-1.5 px. Sombras `--sc-sombra-*` (azuladas). Foco celeste 2 px con offset 2 px; transicion 160 ms, sin rebotes. Titulos en sentence case, sin emoji, "Solcomp" siempre asi. Conector (`components/solcomp/Connector.tsx`) arriba a la izquierda y `Logo` (con subtitulo, `negative` sobre azul).

**Contraste medido (WCAG):**
| Par | Razon |
|---|---|
| Azul oscuro / blanco | 15.96:1 |
| Azul oscuro / celeste claro | 12.05:1 |
| Azul oscuro / tinte celeste | 14.59:1 |
| Gris-600 / blanco (cuerpo) | 5.49:1 |
| Celeste / azul oscuro | 5.78:1 |
| Celeste / blanco | 2.76:1 (no cumple) |
| Verde / blanco | 2.60:1 (no cumple) |
| Blanco / celeste (boton primary) | 2.76:1 (no cumple) |

Celeste y verde sobre blanco: solo texto de 24 px+ o semibold grande, iconos o marcas; nunca cuerpo chico. Texto de cuerpo y etiquetas: azul oscuro o `--sc-gris-600`. `--sc-gris-400` (2.5:1) solo para apoyo no esencial. El texto blanco del boton primary es el valor de marca conservado: usarlo grande y semibold.

