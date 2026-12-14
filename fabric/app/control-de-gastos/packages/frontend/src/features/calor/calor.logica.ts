import type { CeldaCalor } from '@/lib/datos';

const C30 = Math.cos(Math.PI / 6);
const S30 = 0.5;
const rad = (g: number) => (g * Math.PI) / 180;

/** Proyección isométrica de un punto del terreno (x = mes, y = sucursal, z = altura) tras girarlo `ang` grados sobre el eje vertical. `prof` crece hacia el espectador. */
export function proyectar(x: number, y: number, z: number, ang: number, esc = 1) {
  const c = Math.cos(rad(ang)), s = Math.sin(rad(ang));
  const xr = x * c - y * s, yr = x * s + y * c;
  return { sx: (xr - yr) * C30 * esc, sy: (xr + yr) * S30 * esc - z, prof: xr + yr };
}

export type Pt = [number, number];
export type Barra3D = { sup: Pt[]; lados: { pts: Pt[]; izq: boolean }[]; prof: number };

// Caras laterales: arista i va de la esquina i a la i+1; normal saliente en ejes del terreno.
const ESQ: Pt[] = [[-1, -1], [1, -1], [1, 1], [-1, 1]];
const NORM: Pt[] = [[0, -1], [1, 0], [0, 1], [-1, 0]];

/** Geometría de una barra centrada en (cx, cy) con semilados (a, b) y altura h. Solo devuelve las caras laterales visibles. */
export function geometriaBarra(cx: number, cy: number, a: number, b: number, h: number, ang: number, esc = 1): Barra3D {
  const c = Math.cos(rad(ang)), s = Math.sin(rad(ang));
  const P = (i: number, z: number): Pt => {
    const p = proyectar(cx + ESQ[i % 4][0] * a, cy + ESQ[i % 4][1] * b, z, ang, esc);
    return [p.sx, p.sy];
  };
  const lados: Barra3D['lados'] = [];
  for (let i = 0; i < 4; i++) {
    const nx = NORM[i][0] * c - NORM[i][1] * s, ny = NORM[i][0] * s + NORM[i][1] * c;
    if (nx + ny > 1e-6) lados.push({ pts: [P(i, 0), P(i + 1, 0), P(i + 1, h), P(i, h)], izq: nx - ny < 0 });
  }
  return { sup: [P(0, h), P(1, h), P(2, h), P(3, h)], lados, prof: proyectar(cx, cy, 0, ang, esc).prof };
}

export const puntos = (p: Pt[]) => p.map(([x, y]) => `${x.toFixed(1)},${y.toFixed(1)}`).join(' ');

export type TonoColor = { signo: 'sobre' | 'bajo' | 'neutro'; mezcla: number };
const UMBRAL_NEUTRO = 0.03, SATURA = 0.5;

/** Tono por desviación relativa al presupuesto; `mezcla` (0 a 100) es el % del color de acento sobre la superficie. */
export function tonoDesviacion(pct: number | null): TonoColor {
  if (pct === null || Math.abs(pct) < UMBRAL_NEUTRO) return { signo: 'neutro', mezcla: 0 };
  const t = Math.min(1, (Math.abs(pct) - UMBRAL_NEUTRO) / (SATURA - UMBRAL_NEUTRO));
  return { signo: pct > 0 ? 'sobre' : 'bajo', mezcla: Math.round(22 + 78 * t) };
}

export function colorCss({ signo, mezcla }: TonoColor): string {
  if (signo === 'neutro') return 'var(--sc-surface-2)';
  return `color-mix(in srgb, var(${signo === 'sobre' ? '--sc-accent' : '--sc-ok'}) ${mezcla}%, var(--sc-surface))`;
}

export type Matriz = { periodos: string[]; sucursales: { id: number; nombre: string; region: string }[]; celdas: (CeldaCalor | undefined)[][] };

/** Filas = sucursales por región y nombre; columnas = meses. `celdas[fila][col]`. */
export function construirMatriz(datos: CeldaCalor[]): Matriz {
  const periodos = [...new Set(datos.map((d) => d.periodo))].sort();
  const mapa = new Map(datos.map((d) => [d.sucursalId, { id: d.sucursalId, nombre: d.sucursalNombre, region: d.region }]));
  const sucursales = [...mapa.values()].sort((p, q) => p.region.localeCompare(q.region, 'es') || p.nombre.localeCompare(q.nombre, 'es'));
  const f = new Map(sucursales.map((s, i) => [s.id, i])), c = new Map(periodos.map((p, i) => [p, i]));
  const celdas = sucursales.map(() => new Array<CeldaCalor | undefined>(periodos.length));
  for (const d of datos) celdas[f.get(d.sucursalId)!][c.get(d.periodo)!] = d;
  return { periodos, sucursales, celdas };
}

/** Celdas más por encima del presupuesto en quetzales, sin contar el mes parcial. */
export const topDesviaciones = (datos: CeldaCalor[], n = 5) =>
  datos.filter((d) => !d.mesParcial && d.desviacion > 0).sort((p, q) => q.desviacion - p.desviacion).slice(0, n);

export type Pos = { fila: number; col: number };
/** Mueve la celda activa con las flechas, sin salirse de la matriz. */
export function moverCelda(p: Pos, tecla: string, filas: number, cols: number): Pos {
  const d: Record<string, Pos> = { ArrowLeft: { fila: 0, col: -1 }, ArrowRight: { fila: 0, col: 1 }, ArrowUp: { fila: -1, col: 0 }, ArrowDown: { fila: 1, col: 0 } };
  const m = d[tecla];
  if (!m) return p;
  return { fila: Math.min(filas - 1, Math.max(0, p.fila + m.fila)), col: Math.min(cols - 1, Math.max(0, p.col + m.col)) };
}

export const ANG_MIN = 0, ANG_MAX = 180, ANG_INI = 35;
export const limitarAngulo = (a: number) => Math.min(ANG_MAX, Math.max(ANG_MIN, a));
