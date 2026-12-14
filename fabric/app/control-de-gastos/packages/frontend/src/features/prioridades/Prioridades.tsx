import { useEffect, useMemo, useState } from 'react';
import { BarChart3, Percent, Repeat, Store, type LucideIcon } from 'lucide-react';
import { listarPrioridades, type ClaveDesviacion, type Prioridad } from '@/lib/datos';
import { quetzales } from '@/lib/formato';
import { Connector } from '@/components/solcomp/Connector';
import { ChipDesviacion } from '@/features/desviaciones/Desviaciones';
import { filtrarPrioridades, ordenarPrioridades, resumirPrioridades, type Orden } from './prioridades.logica';
import '../pantallas.css';
import '../prioridades.css';

const PASO = 20;
const ORDENES: { id: Orden; texto: string }[] = [{ id: 'puntaje', texto: 'Por puntaje' }, { id: 'monto', texto: 'Por monto' }, { id: 'recurrencia', texto: 'Por recurrencia' }];
const ICONOS: Record<Prioridad['motivos'][number]['codigo'], LucideIcon> = { monto: BarChart3, porcentaje: Percent, recurrencia: Repeat, proveedor: Store };
// Solo la primera vez que se abre la pestana en la sesion.
let yaAnimo = false;

export function Prioridades({ onAbrir }: { onAbrir: (c: ClaveDesviacion) => void }) {
  const [res, setRes] = useState<{ intento: number; filas?: Prioridad[]; error?: true } | null>(null);
  const [intento, setIntento] = useState(0);
  const [region, setRegion] = useState('');
  const [sucursalId, setSucursalId] = useState('');
  const [articulo, setArticulo] = useState('');
  const [orden, setOrden] = useState<Orden>('puntaje');
  const [visibles, setVisibles] = useState(PASO);
  const [animar, setAnimar] = useState(!yaAnimo);

  useEffect(() => {
    let vigente = true;
    listarPrioridades().then((filas) => vigente && setRes({ intento, filas })).catch(() => vigente && setRes({ intento, error: true }));
    return () => { vigente = false; };
  }, [intento]);
  useEffect(() => {
    if (!res?.filas) return;
    yaAnimo = true;
    const t = setTimeout(() => setAnimar(false), 700);
    return () => clearTimeout(t);
  }, [res]);

  const todas = useMemo(() => res?.filas ?? [], [res]);
  const regiones = useMemo(() => [...new Set(todas.map((p) => p.region))].sort(), [todas]);
  const sucursales = useMemo(() => [...new Map(todas.filter((p) => !region || p.region === region).map((p) => [p.sucursalId, p.sucursalNombre])).entries()].sort((a, b) => a[1].localeCompare(b[1])), [todas, region]);
  const filtradas = useMemo(() => ordenarPrioridades(filtrarPrioridades(todas, { region, sucursalId, articulo }), orden), [todas, region, sucursalId, articulo, orden]);
  const resumen = useMemo(() => resumirPrioridades(filtradas), [filtradas]);
  const mostradas = filtradas.slice(0, visibles);
  const periodo = todas[0]?.periodo;
  const filtrado = region !== '' || sucursalId !== '' || articulo.trim() !== '';
  const cambia = (set: (v: string) => void) => (e: { target: { value: string } }) => { set(e.target.value); setVisibles(PASO); };
  const limpiar = () => { setRegion(''); setSucursalId(''); setArticulo(''); setVisibles(PASO); };
  const cargando = res?.intento !== intento;

  return (
    <section aria-labelledby="t-prio" className="pt">
      <div>
        <Connector className="pt-firma" />
        <h1 id="t-prio">Prioridades</h1>
        <p className="pt-apoyo">Estas son las partidas que conviene revisar primero{periodo ? ` en ${periodo}` : ''}, y por qué.</p>
      </div>
      <details className="pt-card pr-como">
        <summary>Cómo se calcula</summary>
        <p>Cada partida (sucursal y artículo del mes) recibe un puntaje de 0 a 100. Se compara con todas las demás en cuatro criterios y cada uno aporta según su peso:</p>
        <ul>
          <li><strong>40 %</strong> cuánto dinero se pasó del presupuesto.</li>
          <li><strong>25 %</strong> cuánto se pasó en proporción al presupuesto.</li>
          <li><strong>20 %</strong> cuántos meses seguidos lleva por encima del presupuesto.</li>
          <li><strong>15 %</strong> cuánto del gasto concentra su proveedor principal.</li>
        </ul>
        <p>Un puntaje alto significa que la partida destaca en varios criterios a la vez. Solo ordena la revisión, no dice que algo esté mal.</p>
      </details>

      <form className="pt-card pt-filtros" aria-label="Filtros" onSubmit={(e) => e.preventDefault()}>
        <label className="pt-etq" htmlFor="p-reg">Región
          <select id="p-reg" className="pt-campo" value={region} onChange={(e) => { setRegion(e.target.value); setSucursalId(''); setVisibles(PASO); }}>
            <option value="">Todas</option>{regiones.map((r) => <option key={r}>{r}</option>)}
          </select></label>
        <label className="pt-etq" htmlFor="p-suc">Sucursal
          <select id="p-suc" className="pt-campo" value={sucursalId} onChange={cambia(setSucursalId)}>
            <option value="">Todas</option>{sucursales.map(([id, n]) => <option key={id} value={id}>{n}</option>)}
          </select></label>
        <label className="pt-etq" htmlFor="p-art">Artículo
          <input id="p-art" className="pt-campo" type="search" value={articulo} onChange={cambia(setArticulo)} placeholder="Código o descripción" /></label>
      </form>

      <div className="pr-barra">
        <div role="group" aria-label="Ordenar por" className="pr-seg">
          {ORDENES.map((o) => <button key={o.id} type="button" aria-pressed={orden === o.id} onClick={() => { setOrden(o.id); setVisibles(PASO); }}>{o.texto}</button>)}
        </div>
      </div>

      {!cargando && !res?.error && (
        <dl className="pr-resumen" aria-label="Resumen en el conjunto filtrado">
          <div className="pt-card"><dt>Partidas por revisar</dt><dd>{resumen.partidas.toLocaleString('es-GT')}</dd></div>
          <div className="pt-card"><dt>Desviación acumulada</dt><dd>{quetzales(resumen.desviacionAcumulada)}</dd></div>
          <div className="pt-card"><dt>Con 3 o más meses seguidos</dt><dd>{resumen.recurrentes.toLocaleString('es-GT')}</dd></div>
          <p className="pr-nota">Cifras en el conjunto filtrado.</p>
        </dl>
      )}

      {!cargando && res?.error && (
        <div role="alert" className="pt-card pt-aviso">
          <p>No pudimos cargar las prioridades. Revisá tu conexión e intentá de nuevo.</p>
          <button type="button" className="pt-btn pt-btn-primario" onClick={() => setIntento(intento + 1)}>Reintentar</button>
        </div>
      )}
      {cargando && <div className="pr-lista" aria-hidden="true">{Array.from({ length: 4 }, (_, i) => <div key={i} className="pt-card pr-esq"><div className="pt-esq" /><div className="pt-esq" /><div className="pt-esq" /></div>)}</div>}
      <div role="status" className="pt-sr">{cargando ? 'Cargando prioridades' : ''}</div>
      {!cargando && !res?.error && filtradas.length === 0 && (
        <div className="pt-card pt-aviso">
          <p>No hay partidas sobre el presupuesto con este filtro. Probá con otra región, otra sucursal o menos texto.</p>
          {filtrado && <button type="button" className="pt-btn" onClick={limpiar}>Limpiar filtros</button>}
        </div>
      )}
      {mostradas.length > 0 && (
        <ol className="pr-lista" aria-label="Partidas por revisar">
          {mostradas.map((p, i) => (
            <li key={`${p.periodo}|${p.sucursalId}|${p.articuloId}`} className={animar && i < 6 ? 'pr-entra' : undefined} style={animar && i < 6 ? { animationDelay: `${40 + i * 40}ms` } : undefined}>
              <button type="button" className="pt-card pr-tarjeta" onClick={() => onAbrir(p)}>
                <span className="pr-pos" aria-hidden="true">#{i + 1}</span>
                <span className="pr-cuerpo">
                  <span className="pt-art">{p.articuloDescripcion}</span>
                  <span className="pt-cod">{p.articuloCodigo}</span>
                  <span className="pt-sub">{p.sucursalNombre}, {p.region}</span>
                  <span className="pr-cifras"><ChipDesviacion valor={p.desviacion} pct={p.desviacionPct} />
                    <span className="pt-sub">{quetzales(p.gastoVigente)} de {quetzales(p.presupuesto)}</span></span>
                  <span className="pr-punt">
                    <span className="pr-med" aria-hidden="true"><span style={{ width: `${Math.max(0, Math.min(100, p.puntaje))}%` }} /></span>
                    <span className="pr-val">Puntaje {Math.round(p.puntaje)}<span className="pt-sub"> de 100</span></span>
                  </span>
                  <span className="pr-motivos">
                    {p.motivos.map((m) => { const I = ICONOS[m.codigo]; return <span key={m.codigo} className="pr-motivo"><I aria-hidden="true" />{m.texto}</span>; })}
                  </span>
                  <span className="pt-sr">, ver detalle, posición {i + 1}</span>
                </span>
              </button>
            </li>
          ))}
        </ol>
      )}
      <div className="pt-pie">
        <span>{!cargando && !res?.error ? `Mostrando ${mostradas.length.toLocaleString('es-GT')} de ${filtradas.length.toLocaleString('es-GT')}` : ''}</span>
        {mostradas.length < filtradas.length && <button type="button" className="pt-btn" onClick={() => setVisibles(visibles + PASO)}>Ver más</button>}
      </div>
    </section>
  );
}
