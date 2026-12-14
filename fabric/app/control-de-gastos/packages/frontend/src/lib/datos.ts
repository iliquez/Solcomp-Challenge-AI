// Única capa de acceso a datos de la interfaz.
// Contratos: gold.vw_desviaciones (conector `gastos`, solo lectura) y entidad Observacion (client.data, propia de la app).
import { validarNuevaObservacion, type NuevaObservacion, type Observacion } from '@rayfin-app/shared';
import { getRayfinClient as getClienteReal } from './rayfin-client';
import { porcentaje, quetzales } from './formato';

export type { NuevaObservacion, Observacion };

// Modo demo: SOLO en desarrollo (import.meta.env.DEV es false en el build, así que la rama y el módulo se eliminan) y con ?demo=1.
const DEMO = import.meta.env.DEV && typeof location !== 'undefined' && new URLSearchParams(location.search).get('demo') === '1';
const getRayfinClient = (): ReturnType<typeof getClienteReal> =>
  DEMO ? import('./datos.demo').then((m) => m.clienteDemo() as unknown as Awaited<ReturnType<typeof getClienteReal>>) : getClienteReal();

export interface Desviacion {
  periodo: string; // 'AAAA-MM'
  sucursalId: number;
  sucursalNombre: string;
  region: string;
  articuloId: number;
  articuloCodigo: string;
  articuloDescripcion: string;
  familiaNombre: string;
  gastoVigente: number;
  presupuesto: number;
  desviacion: number; // gastoVigente - presupuesto
  desviacionPct: number | null; // fracción: 1 = 100 %; null si no hay presupuesto
  mesParcial: boolean;
}
export type DesviacionConConteo = Desviacion & { observaciones: number };
export interface ClaveDesviacion { periodo: string; sucursalId: number; articuloId: number }
export interface FiltrosDesviaciones { periodo?: string; sucursalId?: number; articulo?: string; pagina: number; tamano: number }
/** `total` es null si el servidor no lo informa; `haySiguiente` siempre viene. */
export interface PaginaDesviaciones { filas: DesviacionConConteo[]; total: number | null; haySiguiente: boolean }

const COLS = [
  'periodo', 'sucursalId', 'sucursalNombre', 'region', 'articuloId', 'articuloCodigo', 'articuloDescripcion',
  'familiaNombre', 'gastoVigente', 'presupuesto', 'desviacion', 'desviacionPct', 'mesParcial',
] as const;
const COLS_OBS = ['id', 'periodo', 'sucursalId', 'articuloId', 'texto', 'autor', 'autorNombre', 'creadaEn'] as const;
const PERIODO_INICIAL = '2024-01'; // primer mes de la carga inicial

const clave = (c: ClaveDesviacion) => ({ periodo: { eq: c.periodo }, sucursalId: { eq: c.sucursalId }, articuloId: { eq: c.articuloId } });
const claveTxt = (c: ClaveDesviacion) => `${c.periodo}|${c.sucursalId}|${c.articuloId}`;

function aDesviacion(r: Record<string, unknown>): Desviacion {
  const pct = r.desviacionPct;
  return {
    periodo: String(r.periodo), sucursalId: Number(r.sucursalId), sucursalNombre: String(r.sucursalNombre), region: String(r.region),
    articuloId: Number(r.articuloId), articuloCodigo: String(r.articuloCodigo), articuloDescripcion: String(r.articuloDescripcion),
    familiaNombre: String(r.familiaNombre ?? ''), gastoVigente: Number(r.gastoVigente), presupuesto: Number(r.presupuesto),
    desviacion: Number(r.desviacion), desviacionPct: pct === null || pct === undefined ? null : Number(pct),
    mesParcial: r.mesParcial === true || r.mesParcial === 'true' || r.mesParcial === 1,
  };
}

/** Observaciones por clave con UNA consulta (la lista es corta); el conteo exacto se hace aquí. */
async function contarObservaciones(claves: ClaveDesviacion[]): Promise<Map<string, number>> {
  const cuentas = new Map<string, number>();
  if (claves.length === 0) return cuentas;
  const { data } = await getRayfinClient();
  // shortcut: tope de 5,000 observaciones por consulta; si crecen mucho, pasar a agregación por servidor.
  const filas = await data.Observacion.select(['periodo', 'sucursalId', 'articuloId'])
    .where({ or: claves.map(clave) }).first(5000).execute();
  for (const f of filas) cuentas.set(claveTxt(f), (cuentas.get(claveTxt(f)) ?? 0) + 1);
  return cuentas;
}

// La paginación del servidor es por cursor (solo hacia adelante): se recuerda el cursor de inicio de cada página.
const cursores = new Map<string, (string | undefined)[]>();

export async function listarDesviaciones(f: FiltrosDesviaciones): Promise<PaginaDesviaciones> {
  const { connectors } = await getRayfinClient();
  const q = f.articulo?.trim();
  const filtro = {
    ...(f.periodo ? { periodo: { eq: f.periodo } } : {}),
    ...(f.sucursalId ? { sucursalId: { eq: f.sucursalId } } : {}),
    ...(q ? { or: [{ articuloCodigo: { contains: q } }, { articuloDescripcion: { contains: q } }] } : {}),
  };
  const llave = JSON.stringify([filtro, f.tamano]);
  const inicios = cursores.get(llave) ?? [undefined];
  cursores.set(llave, inicios);

  // Camina desde la última página conocida hasta la pedida (normalmente 0 pasos extra).
  let p = Math.min(f.pagina, inicios.length - 1);
  for (;;) {
    const base = connectors.gastos.VwDesviaciones.select(COLS).where(filtro)
      .orderBy({ desviacionAbs: 'desc', periodo: 'asc', sucursalId: 'asc', articuloId: 'asc' }).first(f.tamano);
    const cursor = inicios[p];
    const r = await (cursor ? base.after(cursor) : base).executePaginated();
    if (r.endCursor) inicios[p + 1] = r.endCursor;
    if (p === f.pagina) {
      const filas = r.items.map((i) => aDesviacion(i));
      const cuentas = await contarObservaciones(filas);
      return {
        filas: filas.map((d) => ({ ...d, observaciones: cuentas.get(claveTxt(d)) ?? 0 })),
        total: r.totalCount ?? null,
        haySiguiente: r.hasNextPage,
      };
    }
    if (!r.hasNextPage) return { filas: [], total: r.totalCount ?? null, haySiguiente: false };
    p++;
  }
}

/** Devuelve null si la desviación no existe. */
export async function obtenerDesviacion(c: ClaveDesviacion): Promise<DesviacionConConteo | null> {
  const { connectors } = await getRayfinClient();
  const r = await connectors.gastos.VwDesviaciones.findByKey(
    { periodo: c.periodo, sucursalId: c.sucursalId, articuloId: c.articuloId }, COLS);
  if (!r) return null;
  const d = aDesviacion(r);
  return { ...d, observaciones: (await contarObservaciones([d])).get(claveTxt(d)) ?? 0 };
}

/** Más recientes primero. */
export async function listarObservaciones(c: ClaveDesviacion): Promise<Observacion[]> {
  const { data } = await getRayfinClient();
  const filas = await data.Observacion.select(COLS_OBS).where(clave(c)).orderBy({ creadaEn: 'desc' }).first(200).execute();
  return filas.map((o) => ({ ...o, autorNombre: o.autorNombre ?? undefined, creadaEn: new Date(o.creadaEn) }));
}

/** autor (= sub de la sesión) y creadaEn los pone la app, no la persona. */
export async function crearObservacion(n: NuevaObservacion): Promise<Observacion> {
  const errores = validarNuevaObservacion(n);
  if (errores.length) throw new Error(errores.join(' '));
  const cliente = await getRayfinClient();
  const user = cliente.auth.getSession().user;
  if (!user) throw new Error('Tu sesión venció. Volvé a ingresar.');
  const nueva = { ...n, texto: n.texto.trim(), autor: user.id, autorNombre: user.email || undefined, creadaEn: new Date() };
  const r = await cliente.data.Observacion.create(nueva);
  return { ...nueva, id: r.id };
}

export interface OpcionesFiltros { periodos: string[]; sucursales: { id: number; nombre: string }[] }

/** Meses (del primero cargado al último de la vista) y sucursales, sin recorrer las 50,400 filas. */
export async function listarFiltros(): Promise<OpcionesFiltros> {
  const { connectors } = await getRayfinClient();
  const vista = connectors.gastos.VwDesviaciones;
  const [ultima] = await vista.select(['periodo', 'articuloId']).orderBy({ periodo: 'desc' }).first(1).execute();
  if (!ultima) return { periodos: [], sucursales: [] };
  // Las sucursales salen de un solo artículo (≤ 12 × meses filas); shortcut: faltaría una sucursal que nunca tuvo ese artículo.
  const filas = await vista.select(['sucursalId', 'sucursalNombre']).where({ articuloId: { eq: Number(ultima.articuloId) } }).first(1000).execute();
  const mapa = new Map(filas.map((s) => [Number(s.sucursalId), String(s.sucursalNombre)]));
  return { periodos: rangoMeses(PERIODO_INICIAL, String(ultima.periodo)), sucursales: [...mapa].map(([id, nombre]) => ({ id, nombre })).sort((a, b) => a.nombre.localeCompare(b.nombre, 'es')) };
}

/** Meses de `desde` a `hasta` (AAAA-MM), del más reciente al más antiguo. */
export function rangoMeses(desde: string, hasta: string): string[] {
  const out: string[] = [];
  let [y, m] = hasta.split('-').map(Number);
  while (`${y}-${String(m).padStart(2, '0')}` >= desde) {
    out.push(`${y}-${String(m).padStart(2, '0')}`);
    if (--m === 0) { m = 12; y--; }
  }
  return out;
}

// ---- Serie histórica, prioridades y mapa de calor ----

/** Nombres de entidad del conector `gastos`: único lugar a ajustar si A2 los llama distinto. */
const ENTIDADES = { desviaciones: 'VwDesviaciones', calor: 'VwCalorSucursalMes', prioridades: 'VwPrioridades' } as const;
const TOPE_FILAS = 2000;
const PAGINA = 500;

type Fila = Record<string, unknown>;
interface ConsultaPaginable { after(c: string): ConsultaPaginable; executePaginated(): Promise<{ items: Fila[]; hasNextPage: boolean; endCursor?: string | null }> }
interface Fuente { select(cols: readonly string[]): { where(f: object): { orderBy(o: object): { first(n: number): ConsultaPaginable } }; orderBy(o: object): { first(n: number): ConsultaPaginable } } }

/** Concatena páginas por cursor hasta agotar o llegar a TOPE_FILAS. */
async function leerTodo(armar: () => ConsultaPaginable): Promise<Fila[]> {
  const filas: Fila[] = [];
  let cursor: string | undefined;
  while (filas.length < TOPE_FILAS) {
    const base = armar();
    const r = await (cursor ? base.after(cursor) : base).executePaginated();
    filas.push(...r.items);
    if (!r.hasNextPage || !r.endCursor) break;
    cursor = r.endCursor;
  }
  return filas.slice(0, TOPE_FILAS);
}
const fuente = async (nombre: string): Promise<Fuente> => ((await getRayfinClient()).connectors.gastos as unknown as Record<string, Fuente>)[nombre];

export type PuntoSerie = { periodo: string; gasto: number; presupuesto: number; desviacion: number; mesParcial: boolean };

/** Todos los meses de una sucursal + artículo, del más antiguo al más reciente (35 filas). */
export async function serieHistorica(sucursalId: number, articuloId: number): Promise<PuntoSerie[]> {
  const v = await fuente(ENTIDADES.desviaciones);
  const filas = await leerTodo(() => v.select(COLS).where({ sucursalId: { eq: sucursalId }, articuloId: { eq: articuloId } }).orderBy({ periodo: 'asc' }).first(PAGINA));
  return filas.map(aDesviacion).map((d) => ({ periodo: d.periodo, gasto: d.gastoVigente, presupuesto: d.presupuesto, desviacion: d.desviacion, mesParcial: d.mesParcial }));
}

export type Motivo = { codigo: 'monto' | 'porcentaje' | 'recurrencia' | 'proveedor'; texto: string };
export type Prioridad = {
  periodo: string; sucursalId: number; sucursalNombre: string; region: string;
  articuloId: number; articuloCodigo: string; articuloDescripcion: string; familiaNombre: string;
  gastoVigente: number; presupuesto: number; desviacion: number; desviacionPct: number | null;
  mesesConsecutivosSobre: number; desviacionAcum12m: number;
  proveedorTopNombre: string | null; proveedorTopParticipacion: number | null; puntaje: number; motivos: Motivo[];
};

export const UMBRALES = { porcentaje: 0.25, meses: 3, proveedor: 0.5, montoQ: 5000, montoTop: 10 } as const;

/**
 * Motivos por los que una partida se revisa primero. `minTop` es la desviación de la décima mayor del conjunto
 * (listarPrioridades la calcula); sin él solo cuenta el umbral en quetzales.
 */
export function calcularMotivos(p: Omit<Prioridad, 'motivos'>, minTop = Infinity): Motivo[] {
  const m: Motivo[] = [];
  if (p.desviacion >= UMBRALES.montoQ || p.desviacion >= minTop) m.push({ codigo: 'monto', texto: `Mayor desviación en quetzales (${quetzales(p.desviacion)})` });
  if (p.desviacionPct !== null && p.desviacionPct >= UMBRALES.porcentaje) m.push({ codigo: 'porcentaje', texto: `Se pasó ${UMBRALES.porcentaje * 100} % o más del presupuesto (${porcentaje(p.desviacionPct)})` });
  if (p.mesesConsecutivosSobre >= UMBRALES.meses) m.push({ codigo: 'recurrencia', texto: `${p.mesesConsecutivosSobre} meses seguidos por encima del presupuesto` });
  if (p.proveedorTopParticipacion !== null && p.proveedorTopParticipacion >= UMBRALES.proveedor) m.push({ codigo: 'proveedor', texto: `Un proveedor concentra ${Math.round(p.proveedorTopParticipacion * 100)} % del gasto` });
  return m;
}

const nulable = (x: unknown) => (x === null || x === undefined ? null : Number(x));

/** Partidas sobre presupuesto del último mes completo, de mayor a menor puntaje. */
export async function listarPrioridades(): Promise<Prioridad[]> {
  const v = await fuente(ENTIDADES.prioridades);
  const cols = ['periodo', 'sucursalId', 'sucursalNombre', 'region', 'articuloId', 'articuloCodigo', 'articuloDescripcion', 'familiaNombre', 'gastoVigente', 'presupuesto', 'desviacion', 'desviacionPct',
    'mesesConsecutivosSobre', 'desviacionAcum12m', 'proveedorTopNombre', 'proveedorTopParticipacion', 'puntaje'];
  const filas = await leerTodo(() => v.select(cols).orderBy({ puntaje: 'desc', sucursalId: 'asc', articuloId: 'asc' }).first(PAGINA));
  const base = filas.map((r) => ({
    periodo: String(r.periodo), sucursalId: Number(r.sucursalId), sucursalNombre: String(r.sucursalNombre), region: String(r.region),
    articuloId: Number(r.articuloId), articuloCodigo: String(r.articuloCodigo), articuloDescripcion: String(r.articuloDescripcion), familiaNombre: String(r.familiaNombre ?? ''),
    gastoVigente: Number(r.gastoVigente), presupuesto: Number(r.presupuesto), desviacion: Number(r.desviacion), desviacionPct: nulable(r.desviacionPct),
    mesesConsecutivosSobre: Number(r.mesesConsecutivosSobre), desviacionAcum12m: Number(r.desviacionAcum12m),
    proveedorTopNombre: r.proveedorTopNombre == null ? null : String(r.proveedorTopNombre), proveedorTopParticipacion: nulable(r.proveedorTopParticipacion), puntaje: Number(r.puntaje),
  }));
  const orden = base.map((p) => p.desviacion).sort((a, b) => b - a);
  const minTop = orden.length ? orden[Math.min(UMBRALES.montoTop, orden.length) - 1] : Infinity;
  return base.map((p) => ({ ...p, motivos: calcularMotivos(p, minTop) })).sort((a, b) => b.puntaje - a.puntaje);
}

export type CeldaCalor = { periodo: string; sucursalId: number; sucursalNombre: string; region: string; gastoVigente: number; presupuesto: number; desviacion: number; desviacionPct: number | null; mesParcial: boolean };

/** Sucursal x mes (12 x 35 = 420), por periodo y sucursal. */
export async function matrizCalor(): Promise<CeldaCalor[]> {
  const v = await fuente(ENTIDADES.calor);
  const cols = ['periodo', 'sucursalId', 'sucursalNombre', 'region', 'gastoVigente', 'presupuesto', 'desviacion', 'desviacionPct', 'mesParcial'];
  const filas = await leerTodo(() => v.select(cols).orderBy({ periodo: 'asc', sucursalId: 'asc' }).first(PAGINA));
  return filas.map((r) => ({
    periodo: String(r.periodo), sucursalId: Number(r.sucursalId), sucursalNombre: String(r.sucursalNombre), region: String(r.region),
    gastoVigente: Number(r.gastoVigente), presupuesto: Number(r.presupuesto), desviacion: Number(r.desviacion), desviacionPct: nulable(r.desviacionPct),
    mesParcial: r.mesParcial === true || r.mesParcial === 'true' || r.mesParcial === 1,
  }));
}
