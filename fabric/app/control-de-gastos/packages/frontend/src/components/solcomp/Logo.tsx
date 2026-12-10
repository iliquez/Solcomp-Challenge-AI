/**
 * Logotipo oficial de Solcomp (ya incluye el subtitulo; nunca se usa sin el).
 * Version a color en tema claro y blanca en oscuro, conmutadas por CSS segun [data-theme] (sin parpadeo).
 * `negative` fuerza la version blanca (sobre azul oscuro fijo). Ancho minimo ~76 px. No recolorear.
 */
export function Logo({
  negative = false,
  width = 160,
  className = '',
}: {
  negative?: boolean;
  width?: number;
  className?: string;
}) {
  const w = Math.max(width, 76);
  if (negative) {
    return <img src="/logo-solcomp-blanco.png" alt="Solcomp, Soluciones Computarizadas" width={w} className={className} />;
  }
  return (
    <>
      <img
        src="/logo-solcomp-color.png"
        alt="Solcomp, Soluciones Computarizadas"
        width={w}
        className={`block [[data-theme=dark]_&]:hidden ${className}`}
      />
      <img
        src="/logo-solcomp-blanco.png"
        alt="Solcomp, Soluciones Computarizadas"
        width={w}
        className={`hidden [[data-theme=dark]_&]:block ${className}`}
      />
    </>
  );
}
