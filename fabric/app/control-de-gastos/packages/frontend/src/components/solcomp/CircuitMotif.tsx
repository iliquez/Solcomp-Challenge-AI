/** Motivo de circuito de la marca: lineas y nodos a baja opacidad, anclado a la esquina superior derecha del encabezado. */
export function CircuitMotif({ className = '' }: { className?: string }) {
  return (
    <svg
      aria-hidden="true"
      focusable="false"
      viewBox="0 0 360 120"
      className={`pointer-events-none text-[var(--sc-accent)] ${className}`}
      style={{ opacity: 'var(--sc-circuit)' }}
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
    >
      <path d="M360 28H250l-22 22H160" />
      <path d="M360 62H290l-18 18h-70" />
      <path d="M360 96H318l-14-14" />
      <circle cx="154" cy="50" r="6" />
      <circle cx="196" cy="80" r="6" />
      <circle cx="298" cy="76" r="6" fill="currentColor" stroke="none" />
      <circle cx="250" cy="28" r="4" fill="currentColor" stroke="none" />
    </svg>
  );
}
