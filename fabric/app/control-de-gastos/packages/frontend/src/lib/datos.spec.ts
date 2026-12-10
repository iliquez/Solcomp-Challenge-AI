import { beforeEach, describe, expect, it, vi } from 'vitest';
import { crearClienteFalso } from './datos.fixtures';
import { crearObservacion, listarDesviaciones, listarFiltros, listarObservaciones, obtenerDesviacion, rangoMeses } from './datos';
import { porcentaje, quetzales, validarTexto } from './formato';

let falso = crearClienteFalso();
vi.mock('./rayfin-client', () => ({ getRayfinClient: async () => falso.cliente }));
beforeEach(() => { falso = crearClienteFalso(); });

describe('desviaciones', () => {
  it('ordena por desviación absoluta y filtra por mes', async () => {
    const { filas, total } = await listarDesviaciones({ periodo: '2026-11', pagina: 0, tamano: 100 });
    expect(total).toBe(9);
    expect(filas.every((f) => f.mesParcial)).toBe(true);
    const abs = filas.map((f) => Math.abs(f.desviacion));
    expect(abs).toEqual([...abs].sort((a, b) => b - a));
  });
  it('pagina en el servidor con cursor, también saltando páginas', async () => {
    const p0 = await listarDesviaciones({ pagina: 0, tamano: 5 });
    const p1 = await listarDesviaciones({ pagina: 1, tamano: 5 });
    const p3 = await listarDesviaciones({ pagina: 3, tamano: 4 }); // sin cursores previos: camina desde la 0
    expect(p0.haySiguiente).toBe(true);
    expect(p1.filas.map((f) => f.articuloId)).not.toEqual(p0.filas.map((f) => f.articuloId));
    expect(p3.filas).toHaveLength(4);
    expect(p3.haySiguiente).toBe(true);
    expect((await listarDesviaciones({ pagina: 4, tamano: 4 })).haySiguiente).toBe(false);
  });
  it('filtra por sucursal y texto de artículo', async () => {
    const { filas } = await listarDesviaciones({ sucursalId: 2, articulo: 'tóner', pagina: 0, tamano: 25 });
    expect(filas).toHaveLength(2);
    expect(filas.every((f) => f.sucursalId === 2 && f.articuloCodigo === 'ART-011')).toBe(true);
  });
  it('conserva desviacionPct null', async () => {
    const { filas } = await listarDesviaciones({ pagina: 0, tamano: 25 });
    expect(filas.some((f) => f.desviacionPct === null)).toBe(true);
  });
  it('obtiene una desviación o null', async () => {
    const d = falso.desviaciones[0];
    const c = { periodo: String(d.periodo), sucursalId: Number(d.sucursalId), articuloId: Number(d.articuloId) };
    expect((await obtenerDesviacion(c))?.articuloCodigo).toBe(d.articuloCodigo);
    expect(await obtenerDesviacion({ ...c, articuloId: 999 })).toBeNull();
  });
  it('arma los filtros sin leer toda la vista', async () => {
    const f = await listarFiltros();
    expect(f.periodos[0]).toBe('2026-11');
    expect(f.periodos.at(-1)).toBe('2024-01');
    expect(f.sucursales.map((s) => s.id).sort()).toEqual([1, 2, 3]);
  });
  it('rango de meses cruza el año', () => {
    expect(rangoMeses('2025-11', '2026-02')).toEqual(['2026-02', '2026-01', '2025-12', '2025-11']);
  });
});

describe('observaciones', () => {
  const c = { periodo: '2026-10', sucursalId: 1, articuloId: 10 };
  it('crea con autor de la sesión, la lista y la cuenta por fila', async () => {
    const o = await crearObservacion({ ...c, texto: '  Compra extraordinaria  ' });
    expect(o).toMatchObject({ autor: 'sub-1', autorNombre: 'ana@solcomp.test', texto: 'Compra extraordinaria' });
    expect(falso.observaciones[0].autor).toBe('sub-1');
    expect((await listarObservaciones(c)).map((x) => x.texto)).toEqual(['Compra extraordinaria']);
    expect((await obtenerDesviacion(c))?.observaciones).toBe(1);
    const { filas } = await listarDesviaciones({ periodo: '2026-10', sucursalId: 1, pagina: 0, tamano: 25 });
    expect(filas.find((f) => f.articuloId === 10)?.observaciones).toBe(1);
  });
  it('rechaza texto vacío y sesión vencida', async () => {
    await expect(crearObservacion({ ...c, texto: '   ' })).rejects.toThrow();
    falso = crearClienteFalso(null);
    await expect(crearObservacion({ ...c, texto: 'x' })).rejects.toThrow('sesión');
  });
});

describe('validación y formato', () => {
  it('valida 1 a 1,000', () => {
    expect(validarTexto('  ')).not.toBeNull();
    expect(validarTexto('a')).toBeNull();
    expect(validarTexto('a'.repeat(1000))).toBeNull();
    expect(validarTexto('a'.repeat(1001))).not.toBeNull();
  });
  it('formatea quetzales y porcentaje como fracción', () => {
    expect(quetzales(1234.5)).toBe('Q 1,234.50');
    expect(quetzales(-5)).toBe('-Q 5.00');
    expect(porcentaje(1)).toBe('+100.00 %');
    expect(porcentaje(-0.255)).toBe('-25.50 %');
    expect(porcentaje(null)).toBe('-');
  });
});
