import { describe, expect, it } from 'vitest';
import type { CeldaCalor } from '@/lib/datos';
import { colorCss, construirMatriz, geometriaBarra, limitarAngulo, moverCelda, proyectar, tonoDesviacion, topDesviaciones } from './calor.logica';

const celda = (periodo: string, id: number, desviacion: number, extra: Partial<CeldaCalor> = {}): CeldaCalor =>
  ({ periodo, sucursalId: id, sucursalNombre: `S${id}`, region: id % 2 ? 'Sur' : 'Norte', gastoVigente: 100, presupuesto: 100 - desviacion, desviacion, desviacionPct: 0, mesParcial: false, ...extra });

describe('proyectar', () => {
  it('a 0 grados: x va a la derecha-abajo, y a la izquierda-abajo, z sube', () => {
    const o = proyectar(0, 0, 0, 0), x = proyectar(1, 0, 0, 0), y = proyectar(0, 1, 0, 0), z = proyectar(0, 0, 5, 0);
    expect(o).toEqual({ sx: 0, sy: 0, prof: 0 });
    expect(x.sx).toBeGreaterThan(0); expect(x.sy).toBeCloseTo(0.5);
    expect(y.sx).toBeLessThan(0); expect(y.sy).toBeCloseTo(0.5);
    expect(z.sy).toBe(-5);
  });
  it('girar 90 grados lleva x al lugar de y', () => {
    const a = proyectar(1, 0, 0, 90), b = proyectar(0, 1, 0, 0);
    expect(a.sx).toBeCloseTo(b.sx); expect(a.sy).toBeCloseTo(b.sy);
  });
});

describe('geometriaBarra', () => {
  it('muestra dos caras laterales en ángulos generales y una a 45 grados', () => {
    expect(geometriaBarra(0, 0, 1, 1, 3, 20).lados).toHaveLength(2);
    expect(geometriaBarra(0, 0, 1, 1, 3, 45).lados).toHaveLength(1);
  });
  it('la tapa queda "h" por encima de la base', () => {
    const g = geometriaBarra(0, 0, 1, 1, 7, 30);
    expect(g.lados[0].pts[0][1] - g.lados[0].pts[3][1]).toBeCloseTo(7);
  });
});

describe('tonoDesviacion', () => {
  it('cerca de cero o sin presupuesto es neutro', () => {
    expect(tonoDesviacion(null).signo).toBe('neutro'); expect(tonoDesviacion(0.01).signo).toBe('neutro');
    expect(colorCss(tonoDesviacion(-0.02))).toBe('var(--sc-surface-2)');
  });
  it('sobre = acento, bajo = verde, y la intensidad crece y se satura', () => {
    expect(tonoDesviacion(0.1).signo).toBe('sobre'); expect(tonoDesviacion(-0.1).signo).toBe('bajo');
    expect(tonoDesviacion(0.3).mezcla).toBeGreaterThan(tonoDesviacion(0.1).mezcla);
    expect(tonoDesviacion(5).mezcla).toBe(100);
    expect(colorCss(tonoDesviacion(-0.5))).toContain('--sc-ok');
  });
});

describe('matriz, ranking y teclado', () => {
  const datos = [celda('2024-02', 2, 50), celda('2024-01', 1, 10), celda('2024-01', 2, 900, { mesParcial: true }), celda('2024-02', 1, -30)];
  it('ordena por región y nombre, meses ascendentes', () => {
    const m = construirMatriz(datos);
    expect(m.periodos).toEqual(['2024-01', '2024-02']);
    expect(m.sucursales.map((s) => s.id)).toEqual([2, 1]); // Norte antes que Sur
    expect(m.celdas[1][0]?.desviacion).toBe(10);
  });
  it('top ignora mes parcial y negativos', () => {
    expect(topDesviaciones(datos, 5).map((d) => d.desviacion)).toEqual([50, 10]);
    expect(topDesviaciones(datos, 1)).toHaveLength(1);
  });
  it('flechas se detienen en los bordes y otras teclas no mueven', () => {
    expect(moverCelda({ fila: 0, col: 0 }, 'ArrowLeft', 12, 35)).toEqual({ fila: 0, col: 0 });
    expect(moverCelda({ fila: 11, col: 34 }, 'ArrowDown', 12, 35)).toEqual({ fila: 11, col: 34 });
    expect(moverCelda({ fila: 3, col: 3 }, 'ArrowRight', 12, 35)).toEqual({ fila: 3, col: 4 });
    expect(moverCelda({ fila: 3, col: 3 }, 'a', 12, 35)).toEqual({ fila: 3, col: 3 });
  });
  it('limita el ángulo', () => { expect(limitarAngulo(-9)).toBe(0); expect(limitarAngulo(999)).toBe(180); });
});
