import type { Prioridad } from '@/lib/datos';

export type Orden = 'puntaje' | 'monto' | 'recurrencia';
export interface FiltrosPrioridad { region: string; sucursalId: string; articulo: string }

const norm = (s: string) => s.normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().trim();

export function filtrarPrioridades(filas: Prioridad[], f: FiltrosPrioridad): Prioridad[] {
  const q = norm(f.articulo);
  return filas.filter((p) =>
    (!f.region || p.region === f.region) &&
    (!f.sucursalId || String(p.sucursalId) === f.sucursalId) &&
    (!q || norm(`${p.articuloCodigo} ${p.articuloDescripcion}`).includes(q)));
}

/** Copia ordenada; desempata por puntaje y luego por monto para que el orden sea estable. */
export function ordenarPrioridades(filas: Prioridad[], orden: Orden): Prioridad[] {
  const clave = (p: Prioridad) => orden === 'monto' ? p.desviacion : orden === 'recurrencia' ? p.mesesConsecutivosSobre : p.puntaje;
  return [...filas].sort((a, b) => clave(b) - clave(a) || b.puntaje - a.puntaje || b.desviacion - a.desviacion);
}

export function resumirPrioridades(filas: Prioridad[]) {
  return {
    partidas: filas.length,
    desviacionAcumulada: Math.round(filas.reduce((s, p) => s + p.desviacion, 0) * 100) / 100,
    recurrentes: filas.filter((p) => p.mesesConsecutivosSobre >= 3).length,
  };
}
