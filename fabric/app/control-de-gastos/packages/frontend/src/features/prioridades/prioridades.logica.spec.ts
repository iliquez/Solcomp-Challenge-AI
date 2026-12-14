import { describe, expect, it } from 'vitest';
import type { Prioridad } from '@/lib/datos';
import { filtrarPrioridades, ordenarPrioridades, resumirPrioridades } from './prioridades.logica';

const p = (o: Partial<Prioridad>): Prioridad => ({
  periodo: '2026-10', sucursalId: 1, sucursalNombre: 'Centro', region: 'Metro', articuloId: 1, articuloCodigo: 'A1', articuloDescripcion: 'Cafe molido',
  familiaNombre: 'F', gastoVigente: 0, presupuesto: 0, desviacion: 0, desviacionPct: null, mesesConsecutivosSobre: 0, desviacionAcum12m: 0,
  proveedorTopNombre: null, proveedorTopParticipacion: null, puntaje: 0, motivos: [], ...o });

const filas = [p({ articuloId: 1, puntaje: 50, desviacion: 100, mesesConsecutivosSobre: 1 }),
  p({ articuloId: 2, sucursalId: 2, region: 'Norte', articuloCodigo: 'B2', articuloDescripcion: 'Azúcar', puntaje: 80, desviacion: 10, mesesConsecutivosSobre: 4 }),
  p({ articuloId: 3, puntaje: 80, desviacion: 30, mesesConsecutivosSobre: 3 })];

describe('prioridades', () => {
  it('ordena por criterio y no muta', () => {
    expect(ordenarPrioridades(filas, 'puntaje').map((x) => x.articuloId)).toEqual([3, 2, 1]);
    expect(ordenarPrioridades(filas, 'monto').map((x) => x.articuloId)).toEqual([1, 3, 2]);
    expect(ordenarPrioridades(filas, 'recurrencia').map((x) => x.articuloId)).toEqual([2, 3, 1]);
    expect(filas[0].articuloId).toBe(1);
  });
  it('filtra por region, sucursal y texto sin acentos', () => {
    expect(filtrarPrioridades(filas, { region: 'Norte', sucursalId: '', articulo: '' })).toHaveLength(1);
    expect(filtrarPrioridades(filas, { region: '', sucursalId: '1', articulo: '' })).toHaveLength(2);
    expect(filtrarPrioridades(filas, { region: '', sucursalId: '', articulo: 'azucar' })[0].articuloId).toBe(2);
  });
  it('resume', () => {
    expect(resumirPrioridades(filas)).toEqual({ partidas: 3, desviacionAcumulada: 140, recurrentes: 2 });
    expect(resumirPrioridades([])).toEqual({ partidas: 0, desviacionAcumulada: 0, recurrentes: 0 });
  });
});
