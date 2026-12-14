import { describe, expect, it } from 'vitest';
import type { PuntoSerie } from '@/lib/datos';
import { abreviar, derivados, escalaX, escalaY, indicesEtiqueta, marcasY, moverIndice } from './serie.logica';

const pt = (periodo: string, gasto: number, presupuesto: number, mesParcial = false): PuntoSerie =>
  ({ periodo, gasto, presupuesto, desviacion: gasto - presupuesto, mesParcial });
const serie = (f: (i: number) => [number, number]) =>
  Array.from({ length: 35 }, (_, i) => { const [g, p] = f(i); return pt(`${2024 + Math.floor(i / 12)}-${String((i % 12) + 1).padStart(2, '0')}`, g, p, i === 34); });

describe('serie', () => {
  it('abrevia quetzales', () => {
    expect(abreviar(12000)).toBe('Q 12 mil');
    expect(abreviar(2500000)).toBe('Q 2.5 M');
    expect(abreviar(0)).toBe('Q 0');
  });
  it('marcas y escalas', () => {
    const m = marcasY(11800);
    expect(m[0]).toBe(0); expect(m.at(-1)!).toBeGreaterThanOrEqual(11800); expect(m.length).toBeLessThanOrEqual(5);
    expect(escalaX(0, 35, 100)).toBe(0); expect(escalaX(34, 35, 100)).toBe(100);
    expect(escalaY(50, 100, 200)).toBe(100);
    expect(marcasY(0)).toEqual([0, 1]);
  });
  it('etiquetas por trimestre', () => {
    expect(indicesEtiqueta(serie(() => [1, 1]))).toEqual([0, 3, 6, 9, 12, 15, 18, 21, 24, 27, 30, 33]);
  });
  it('derivados y tendencia', () => {
    const s = serie((i) => [i < 28 ? 100 : 130, 100]);
    const d = derivados(s);
    expect(d.mesesSobre).toBe(7); expect(d.total).toBe(35);
    expect(d.mayor?.periodo).toBe('2026-05'); expect(d.tendencia).toBe('sube');
    expect(derivados(serie(() => [100, 100])).tendencia).toBe('estable');
    expect(derivados(serie((i) => [i < 28 ? 130 : 100, 100])).tendencia).toBe('baja');
    expect(derivados([]).mayor).toBeNull();
  });
  it('teclado', () => {
    expect(moverIndice(0, 35, 'ArrowLeft')).toBe(0);
    expect(moverIndice(34, 35, 'ArrowRight')).toBe(34);
    expect(moverIndice(5, 35, 'ArrowRight')).toBe(6);
    expect(moverIndice(5, 35, 'End')).toBe(34);
    expect(moverIndice(5, 35, 'a')).toBe(5);
  });
});
