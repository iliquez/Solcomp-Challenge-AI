const nf = new Intl.NumberFormat('es-GT', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
export const quetzales = (n: number) => `${n < 0 ? '-' : ''}Q ${nf.format(Math.abs(n))}`;
/** `n` es fracción (1 = 100 %); null (sin presupuesto) se muestra como "-". */
export const porcentaje = (n: number | null) => (n === null ? '-' : `${n > 0 ? '+' : ''}${nf.format(n * 100)} %`);
export const fechaHora = (f: Date | string) =>
  new Intl.DateTimeFormat('es-GT', { dateStyle: 'medium', timeStyle: 'short', timeZone: 'America/Guatemala' }).format(new Date(f));
export const MAX_TEXTO = 1000;
/** Devuelve el mensaje de error o null si el texto es válido (1 a 1,000 caracteres, sin contar espacios de los bordes). */
export function validarTexto(t: string): string | null {
  const n = t.trim().length;
  if (n < 1) return 'Escribí qué pasó antes de guardar.';
  if (n > MAX_TEXTO) return `El texto no puede pasar de ${MAX_TEXTO.toLocaleString('es-GT')} caracteres.`;
  return null;
}

/** "hace 2 horas", "hace 3 días"; para fechas futuras o muy recientes cae a "ahora". */
export function fechaRelativa(f: Date | string, ahora = Date.now()): string {
  const s = Math.round((new Date(f).getTime() - ahora) / 1000);
  const rtf = new Intl.RelativeTimeFormat('es-GT', { numeric: 'auto' });
  for (const [u, seg] of [['day', 86400], ['hour', 3600], ['minute', 60]] as const) if (Math.abs(s) >= seg) return rtf.format(Math.round(s / seg), u);
  return rtf.format(0, 'second');
}
