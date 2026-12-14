import type { PuntoSerie } from '@/lib/datos';

export const abreviar = (n: number) => {
  const a = Math.abs(n), s = n < 0 ? '-' : '';
  if (a >= 1e6) return `${s}Q ${+(a / 1e6).toFixed(1)} M`;
  if (a >= 1e3) return `${s}Q ${Math.round(a / 1e3)} mil`;
  return `${s}Q ${Math.round(a)}`;
};

/** Marcas "bonitas" del eje Y: 0..max con paso 1/2/5 x 10^k, entre 3 y 5 marcas. */
export function marcasY(max: number): number[] {
  if (!(max > 0)) return [0, 1];
  const crudo = max / 3, pot = 10 ** Math.floor(Math.log10(crudo));
  const paso = [1, 2, 5, 10].map((m) => m * pot).find((p) => p >= crudo)!;
  const out: number[] = [];
  for (let v = 0; v < max + paso; v += paso) { out.push(v); if (v >= max) break; }
  return out;
}

export const escalaX = (i: number, n: number, ancho: number) => (n <= 1 ? ancho / 2 : (i / (n - 1)) * ancho);
export const escalaY = (v: number, tope: number, alto: number) => alto - (tope > 0 ? (v / tope) * alto : 0);

/** Indices con etiqueta en el eje X: enero y cada trimestre (ene, abr, jul, oct); el año se pinta en enero. */
export const indicesEtiqueta = (serie: PuntoSerie[]) =>
  serie.flatMap((p, i) => (['01', '04', '07', '10'].includes(p.periodo.slice(5)) ? [i] : []));

export const MESES = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

export type Tendencia = 'sube' | 'baja' | 'estable';
/** Regla: promedio de desviacion de los ultimos 6 meses completos vs. los 6 previos; cambio mayor a 5 % del presupuesto promedio = sube/baja. */
export function derivados(serie: PuntoSerie[]) {
  const sobre = serie.filter((p) => p.desviacion > 0);
  const mayor = sobre.reduce<PuntoSerie | null>((m, p) => (!m || p.desviacion > m.desviacion ? p : m), null);
  const comp = serie.filter((p) => !p.mesParcial);
  const prom = (a: PuntoSerie[]) => (a.length ? a.reduce((s, p) => s + p.desviacion, 0) / a.length : 0);
  const rec = comp.slice(-6), prev = comp.slice(-12, -6);
  const base = rec.length ? rec.reduce((s, p) => s + p.presupuesto, 0) / rec.length : 0;
  const d = prom(rec) - prom(prev);
  const tendencia: Tendencia = prev.length === 0 || Math.abs(d) <= base * 0.05 ? 'estable' : d > 0 ? 'sube' : 'baja';
  return { mesesSobre: sobre.length, total: serie.length, mayor, tendencia };
}

export function moverIndice(i: number, n: number, tecla: string): number {
  if (tecla === 'ArrowLeft') return Math.max(0, i - 1);
  if (tecla === 'ArrowRight') return Math.min(n - 1, i + 1);
  if (tecla === 'Home') return 0;
  if (tecla === 'End') return n - 1;
  return i;
}
