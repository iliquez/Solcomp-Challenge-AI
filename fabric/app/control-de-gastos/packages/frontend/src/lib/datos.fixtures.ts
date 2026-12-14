// Datos y cliente simulados SOLO para pruebas (datos.spec.ts). No importar desde código de producción.

type Fila = Record<string, unknown>;

const sucursales = [[1, 'Guatemala Centro', 'Metropolitana'], [2, 'Mixco', 'Metropolitana'], [3, 'Quetzaltenango', 'Occidente']] as const;
const articulos = [[10, 'ART-010', 'Resma de papel carta'], [11, 'ART-011', 'Tóner negro'], [20, 'ART-020', 'Combustible diésel']] as const;

export function generarDesviaciones(): Fila[] {
  const filas: Fila[] = [];
  let n = 0;
  for (const periodo of ['2026-10', '2026-11']) {
    for (const [sucursalId, sucursalNombre, region] of sucursales) {
      for (const [articuloId, articuloCodigo, articuloDescripcion] of articulos) {
        n++;
        const presupuesto = n % 5 === 0 ? 0 : 5000 + n * 137;
        const gastoVigente = 4000 + ((n * 7919) % 6000);
        const desviacion = gastoVigente - presupuesto;
        filas.push({
          periodo, sucursalId, sucursalNombre, region, articuloId, articuloCodigo, articuloDescripcion, familiaNombre: 'Papelería',
          gastoVigente, presupuesto, desviacion, desviacionAbs: Math.abs(desviacion),
          desviacionPct: presupuesto === 0 ? null : desviacion / presupuesto, mesParcial: periodo === '2026-11',
        });
      }
    }
  }
  return filas; // 18 filas
}

function coincide(f: Fila, w: Record<string, unknown>): boolean {
  return Object.entries(w).every(([k, v]) => {
    if (k === 'or') return (v as Record<string, unknown>[]).some((x) => coincide(f, x));
    const op = v as Record<string, unknown>;
    if ('eq' in op) return f[k] === op.eq;
    if ('contains' in op) return String(f[k]).toLowerCase().includes(String(op.contains).toLowerCase());
    return true;
  });
}

/** Imita el encadenado select/where/orderBy/first/after/executePaginated. El cursor es el desplazamiento. */
class Consulta {
  private w: Record<string, unknown> = {};
  private o: Record<string, 'asc' | 'desc'> = {};
  private n = 100;
  private desde = 0;
  constructor(private readonly filas: Fila[]) {}
  select() { return this; }
  where(w: Record<string, unknown>) { this.w = w; return this; }
  orderBy(o: Record<string, 'asc' | 'desc'>) { this.o = o; return this; }
  first(n: number) { this.n = n; return this; }
  after(c: string) { this.desde = Number(c); return this; }
  private datos() {
    const claves = Object.entries(this.o);
    return this.filas.filter((f) => coincide(f, this.w)).sort((a, b) => {
      for (const [k, dir] of claves) {
        const x = a[k] as number | string, y = b[k] as number | string;
        if (x !== y) return (x < y ? -1 : 1) * (dir === 'desc' ? -1 : 1);
      }
      return 0;
    });
  }
  async execute() { return this.datos().slice(this.desde, this.desde + this.n); }
  async executePaginated() {
    const todas = this.datos();
    const fin = this.desde + this.n;
    return { items: todas.slice(this.desde, fin), hasNextPage: fin < todas.length, endCursor: String(fin), totalCount: todas.length };
  }
}

export function crearClienteFalso(usuario: { id: string; email: string } | null = { id: 'sub-1', email: 'ana@solcomp.test' }, desviaciones: Fila[] = generarDesviaciones(), observaciones: Fila[] = [], extras: Record<string, Fila[]> = {}) {
  const cliente = {
    connectors: {
      gastos: {
        VwDesviaciones: {
          select: () => new Consulta(desviaciones),
          findByKey: async (k: Fila) => desviaciones.find((d) => Object.entries(k).every(([c, v]) => d[c] === v)) ?? null,
        },
        ...Object.fromEntries(Object.entries(extras).map(([n, filas]) => [n, { select: () => new Consulta(filas) }])),
      },
    },
    data: {
      Observacion: {
        select: () => new Consulta(observaciones),
        create: async (n: Fila) => { const o = { id: `obs-${observaciones.length + 1}`, ...n }; observaciones.push(o); return o; },
      },
    },
    auth: { getSession: () => ({ user: usuario }) },
  };
  return { cliente, desviaciones, observaciones };
}

/** ~60 filas variadas para el modo demo (solo desarrollo): positivas, negativas, mes parcial, % nulo, nombres largos. */
export function generarDesviacionesDemo(): Fila[] {
  const suc = [[1, 'Guatemala Centro', 'Metropolitana'], [2, 'Mixco', 'Metropolitana'], [3, 'Quetzaltenango', 'Occidente'], [4, 'Puerto Barrios', 'Oriente']] as const;
  const art = [[10, 'ART-010', 'Resma de papel carta'], [11, 'ART-011', 'Tóner negro'], [20, 'ART-020', 'Combustible diésel'],
    [30, 'ART-030', 'Servicio de mantenimiento preventivo de equipo de climatización y ventilación industrial'], [40, 'ART-040', 'Limpieza']] as const;
  const filas: Fila[] = [];
  let n = 0;
  for (const periodo of ['2026-09', '2026-10', '2026-11']) for (const [sucursalId, sucursalNombre, region] of suc) for (const [articuloId, articuloCodigo, articuloDescripcion] of art) {
    n++;
    const presupuesto = n % 11 === 0 ? 0 : 4000 + ((n * 613) % 9000);
    const gastoVigente = 2500 + ((n * 7919) % 12000);
    const desviacion = gastoVigente - presupuesto;
    filas.push({ periodo, sucursalId, sucursalNombre, region, articuloId, articuloCodigo, articuloDescripcion, familiaNombre: articuloId < 30 ? 'Suministros' : 'Servicios',
      gastoVigente, presupuesto, desviacion, desviacionAbs: Math.abs(desviacion), desviacionPct: presupuesto === 0 ? null : desviacion / presupuesto, mesParcial: periodo === '2026-11' });
  }
  return filas; // 60 filas
}

/** Modelo demo determinista (semilla fija): 12 sucursales x 20 artículos x 35 meses; la matriz y las prioridades salen de las mismas filas. */
export function generarModeloDemo() {
  let semilla = 20261101;
  const azar = () => { semilla = (semilla + 0x6d2b79f5) | 0; let t = Math.imul(semilla ^ (semilla >>> 15), 1 | semilla); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
  const r2 = (n: number) => Math.round(n * 100) / 100;
  const suc = ['Guatemala Centro', 'Mixco', 'Quetzaltenango', 'Puerto Barrios', 'Escuintla', 'Cobán', 'Antigua Guatemala', 'Huehuetenango', 'Zacapa', 'Chimaltenango', 'Retalhuleu', 'Jalapa'];
  const reg = ['Metropolitana', 'Metropolitana', 'Occidente', 'Oriente', 'Sur', 'Norte', 'Central', 'Occidente', 'Oriente', 'Central', 'Sur', 'Oriente'];
  const sesgo = [0.02, 0.0, 0.3, 0.05, -0.05, 0.12, 0.0, 0.28, 0.03, 0.0, 0.22, -0.02]; // sucursales 3, 8 y 11 crónicamente sobre presupuesto
  const fam = ['Suministros', 'Servicios', 'Combustible', 'Mantenimiento'];
  const periodos: string[] = [];
  for (let y = 2024, m = 1; y < 2026 || m <= 11; m === 12 ? (m = 1, y++) : m++) periodos.push(`${y}-${String(m).padStart(2, '0')}`);
  const arts = Array.from({ length: 20 }, (_, i) => ({ id: 10 + i * 10, base: 2000 + azar() * 10000, fam: fam[i % 4], ruido: 0.05 + azar() * 0.25 }));
  const provs = ['Distribuidora Central', 'Suministros del Norte', 'Comercial Los Pinos', 'Servicios Integrales GT'];
  const desviaciones: Fila[] = [];
  const mesesDe = new Map<string, Fila[]>();
  for (const [si, nombre] of suc.entries()) for (const [ai, a] of arts.entries()) {
    const fila = mesesDe.get(`${si}|${ai}`) ?? [];
    mesesDe.set(`${si}|${ai}`, fila);
    for (const [pi, periodo] of periodos.entries()) {
      const est = 1 + 0.12 * Math.sin(((pi % 12) / 12) * 2 * Math.PI); // estacionalidad anual
      const sinPres = si === 4 && ai === 19; // presupuesto 0 en toda la serie: % nulo
      const presupuesto = sinPres ? 0 : r2(a.base * est);
      const parcial = periodo === '2026-11';
      const gasto = r2(a.base * est * (1 + sesgo[si] + (azar() - 0.5) * 2 * a.ruido) * (parcial ? 5 / 30 : 1));
      // el presupuesto de noviembre viene completo; solo el gasto es parcial (5 días)
      const f: Fila = { periodo, sucursalId: si + 1, sucursalNombre: nombre, region: reg[si], articuloId: a.id, articuloCodigo: `ART-${String(a.id).padStart(3, '0')}`,
        articuloDescripcion: `Artículo de ${a.fam.toLowerCase()} ${ai + 1}`, familiaNombre: a.fam, gastoVigente: gasto, presupuesto,
        desviacion: r2(gasto - presupuesto), desviacionAbs: Math.abs(r2(gasto - presupuesto)), desviacionPct: presupuesto === 0 ? null : r2((gasto - presupuesto) / presupuesto * 10000) / 10000, mesParcial: parcial };
      desviaciones.push(f);
      fila.push(f);
    }
  }
  const acum = new Map<string, { g: number; p: number; f: Fila }>();
  for (const f of desviaciones) {
    const k = `${f.periodo}|${f.sucursalId}`;
    const c = acum.get(k) ?? { g: 0, p: 0, f };
    c.g += f.gastoVigente as number; c.p += f.presupuesto as number;
    acum.set(k, c);
  }
  const calor: Fila[] = [...acum.values()].map(({ g, p, f }) => ({
    periodo: f.periodo, sucursalId: f.sucursalId, sucursalNombre: f.sucursalNombre, region: f.region, gastoVigente: r2(g), presupuesto: r2(p),
    desviacion: r2(g - p), desviacionPct: p === 0 ? null : r2((g - p) / p * 10000) / 10000, mesParcial: f.mesParcial,
  })).sort((a, b) => String(a.periodo).localeCompare(String(b.periodo)) || (a.sucursalId as number) - (b.sucursalId as number));
  const prioridades: Fila[] = [];
  for (const meses of mesesDe.values()) {
    const completos = meses.filter((f) => !f.mesParcial);
    const ult = completos.at(-1)!;
    if ((ult.desviacion as number) <= 0) continue;
    let seguidos = 0;
    for (const f of [...completos].reverse()) { if ((f.desviacion as number) > 0) seguidos++; else break; }
    const acum12 = r2(completos.slice(-12).reduce((s, f) => s + (f.desviacion as number), 0));
    const conc = azar() < 0.3;
    const pct = ult.desviacionPct as number | null;
    const part = r2(conc ? 0.5 + azar() * 0.4 : 0.15 + azar() * 0.3);
    prioridades.push({ ...ult, mesesConsecutivosSobre: seguidos, desviacionAcum12m: acum12,
      proveedorTopNombre: provs[Math.floor(azar() * provs.length)], proveedorTopParticipacion: part,
      puntaje: r2((ult.desviacion as number) / 100 + (pct ?? 0) * 100 + seguidos * 5 + (part >= 0.5 ? 10 : 0)) });
  }
  // La vista real da el puntaje como rango percentil (0 a 100); el demo lo imita para no pasarse de 100.
  const ordenado = prioridades.map((p) => p.puntaje as number).sort((a, b) => a - b);
  for (const p of prioridades) p.puntaje = r2(prioridades.length > 1 ? (100 * ordenado.indexOf(p.puntaje as number)) / (prioridades.length - 1) : 100);
  return { desviaciones, calor, prioridades };
}
