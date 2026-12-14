import { beforeEach, describe, expect, it, vi } from 'vitest';
import { crearClienteFalso } from './datos.fixtures';
import { calcularMotivos, UMBRALES, serieHistorica, matrizCalor, listarPrioridades, crearObservacion, listarDesviaciones, listarFiltros, listarObservaciones, obtenerDesviacion, rangoMeses } from './datos';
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

describe('serie, prioridades y calor (demo)', () => {
  beforeEach(async () => {
    const { generarModeloDemo } = await import('./datos.fixtures');
    const m = generarModeloDemo();
    falso = crearClienteFalso(undefined, m.desviaciones, [], { VwCalorSucursalMes: m.calor, VwPrioridades: m.prioridades });
  });
  it('serieHistorica: 35 meses ascendentes con noviembre parcial', async () => {
    const s = await serieHistorica(3, 10);
    expect(s).toHaveLength(35);
    expect(s[0].periodo).toBe('2024-01');
    expect(s.at(-1)).toMatchObject({ periodo: '2026-11', mesParcial: true });
    expect(s.map((x) => x.periodo)).toEqual([...s.map((x) => x.periodo)].sort());
  });
  it('matrizCalor: 420 celdas ordenadas, un % nulo, cuadra con la serie', async () => {
    const c = await matrizCalor();
    expect(c).toHaveLength(420);
    expect(c[0].periodo).toBe('2024-01');
    expect(c.slice(0, 12).map((x) => x.sucursalId)).toEqual([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]);
    expect(c.every((x) => x.desviacionPct !== null)).toBe(true); // la suma de 20 artículos siempre tiene presupuesto
    const suma = (await Promise.all(Array.from({ length: 20 }, (_, i) => serieHistorica(1, 10 + i * 10)))).reduce((s, x) => s + x[0].gasto, 0);
    expect(c[0].gastoVigente).toBeCloseTo(suma, 1);
  });
  it('listarPrioridades: descendente por puntaje, con motivos coherentes', async () => {
    const p = await listarPrioridades();
    expect(p.length).toBeGreaterThan(80);
    expect(p.length).toBeLessThanOrEqual(2000);
    expect(p.map((x) => x.puntaje)).toEqual([...p.map((x) => x.puntaje)].sort((a, b) => b - a));
    expect(p.every((x) => x.desviacion > 0 && x.periodo === '2026-10')).toBe(true);
    expect(p.filter((x) => x.motivos.some((m) => m.codigo === 'monto')).length).toBeGreaterThanOrEqual(10);
    expect(new Set(p.flatMap((x) => x.motivos.map((m) => m.codigo))).size).toBeGreaterThanOrEqual(3);
  });
});

describe('calcularMotivos', () => {
  const base = { periodo: '2026-10', sucursalId: 1, sucursalNombre: 'a', region: 'r', articuloId: 1, articuloCodigo: 'A', articuloDescripcion: 'd', familiaNombre: 'f',
    gastoVigente: 0, presupuesto: 0, desviacion: 100, mesesConsecutivosSobre: 1, desviacionAcum12m: 0, proveedorTopNombre: null as string | null, proveedorTopParticipacion: null as number | null, desviacionPct: 0.1 as number | null, puntaje: 0 };
  const codigos = (o: Partial<typeof base>, top?: number) => calcularMotivos({ ...base, ...o }, top).map((m) => m.codigo);
  it('sin motivos bajo los umbrales', () => expect(codigos({})).toEqual([]));
  it('límites inclusivos', () => {
    expect(codigos({ desviacion: UMBRALES.montoQ })).toEqual(['monto']);
    expect(codigos({ desviacion: UMBRALES.montoQ - 0.01 })).toEqual([]);
    expect(codigos({ desviacionPct: 0.25 })).toEqual(['porcentaje']);
    expect(codigos({ desviacionPct: 0.2499 })).toEqual([]);
    expect(codigos({ mesesConsecutivosSobre: 3 })).toEqual(['recurrencia']);
    expect(codigos({ mesesConsecutivosSobre: 2 })).toEqual([]);
    expect(codigos({ proveedorTopParticipacion: 0.5 })).toEqual(['proveedor']);
    expect(codigos({ proveedorTopParticipacion: 0.49 })).toEqual([]);
  });
  it('top 10 y % nulo', () => {
    expect(codigos({ desviacion: 300 }, 300)).toEqual(['monto']);
    expect(codigos({ desviacion: 299 }, 300)).toEqual([]);
    expect(codigos({ desviacionPct: null })).toEqual([]);
  });
  it('textos con cifras formateadas', () => {
    const t = calcularMotivos({ ...base, desviacion: 6000, desviacionPct: 0.3, mesesConsecutivosSobre: 4, proveedorTopParticipacion: 0.62 }).map((m) => m.texto);
    expect(t).toEqual(['Mayor desviación en quetzales (Q 6,000.00)', 'Se pasó 25 % o más del presupuesto (+30.00 %)', '4 meses seguidos por encima del presupuesto', 'Un proveedor concentra 62 % del gasto']);
  });
});
