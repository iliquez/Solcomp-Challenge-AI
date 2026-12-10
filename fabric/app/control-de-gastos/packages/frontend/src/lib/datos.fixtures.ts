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

export function crearClienteFalso(usuario: { id: string; email: string } | null = { id: 'sub-1', email: 'ana@solcomp.test' }, desviaciones: Fila[] = generarDesviaciones(), observaciones: Fila[] = []) {
  const cliente = {
    connectors: {
      gastos: {
        VwDesviaciones: {
          select: () => new Consulta(desviaciones),
          findByKey: async (k: Fila) => desviaciones.find((d) => Object.entries(k).every(([c, v]) => d[c] === v)) ?? null,
        },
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