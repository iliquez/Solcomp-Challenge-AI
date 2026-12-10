import { describe, expect, it } from 'vitest';
import { validarNuevaObservacion } from './index';

const ok = { periodo: '2026-10', sucursalId: 1, articuloId: 2, texto: 'ok' };
describe('validarNuevaObservacion', () => {
  it('acepta valida', () => expect(validarNuevaObservacion(ok)).toEqual([]));
  it('rechaza periodo, ids y texto', () => {
    expect(validarNuevaObservacion({ ...ok, periodo: '2026-13' })).toHaveLength(1);
    expect(validarNuevaObservacion({ ...ok, sucursalId: 0, articuloId: 1.5 })).toHaveLength(2);
    expect(validarNuevaObservacion({ ...ok, texto: '  ' })).toHaveLength(1);
    expect(validarNuevaObservacion({ ...ok, texto: 'x'.repeat(1001) })).toHaveLength(1);
  });
});
