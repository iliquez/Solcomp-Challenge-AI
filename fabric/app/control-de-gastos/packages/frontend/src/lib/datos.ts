// Única capa de acceso a datos de la interfaz.
// Contratos: gold.vw_desviaciones (conector `gastos`, solo lectura) y entidad Observacion (client.data, propia de la app).
import { validarNuevaObservacion, type NuevaObservacion, type Observacion } from '@rayfin-app/shared';
import { getRayfinClient as getClienteReal } from './rayfin-client';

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
