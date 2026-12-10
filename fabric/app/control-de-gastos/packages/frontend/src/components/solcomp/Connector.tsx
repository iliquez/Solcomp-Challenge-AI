/**
 * Conector Solcomp: circulo con borde - linea - circulo solido. Firma visual; va arriba a la izquierda.
 * Uso: <Connector /> (sirve igual sobre claro u oscuro: celeste + verde). Tamanos fijos del sistema de diseno.
 */
export function Connector({ className = '' }: { className?: string }) {
  return (
    <span aria-hidden="true" className={`inline-flex items-center gap-3 ${className}`}>
      <span className="size-3 rounded-full border-[2.5px] border-[var(--sc-celeste)]" />
      <span className="h-[3px] w-[70px] bg-[var(--sc-celeste)]" />
      <span className="size-3.5 rounded-full bg-[var(--sc-verde)]" />
    </span>
  );
}
