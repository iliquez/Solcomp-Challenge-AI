import { useEffect, useState } from 'react';
import { listarDesviaciones, listarFiltros, type ClaveDesviacion, type OpcionesFiltros, type PaginaDesviaciones } from '@/lib/datos';
import { porcentaje, quetzales } from '@/lib/formato';
import { Connector } from '@/components/solcomp/Connector';
import '../pantallas.css';

const TAMANO = 25;
const MOTIVO_PARCIAL = 'Mes parcial: el mes todavía no tiene todos sus días cargados, así que el gasto no es comparable con el presupuesto completo.';

export function ChipDesviacion({ valor, pct }: { valor: number; pct: number | null }) {
  const sobre = valor >= 0;
  return (
    <span className={`pt-chip ${sobre ? 'pt-chip-sobre' : 'pt-chip-bajo'}`}>
      <svg viewBox="0 0 12 12" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
        {sobre ? <path d="M6 10V2M2.5 5.5 6 2l3.5 3.5" /> : <path d="M6 2v8M2.5 6.5 6 10l3.5-3.5" />}
      </svg>
      <span>{quetzales(Math.abs(valor))} ({porcentaje(pct)})</span>
      <span className="pt-sr">{sobre ? ', sobre el presupuesto' : ', bajo el presupuesto'}</span>
    </span>
  );
}

export function Desviaciones({ onAbrir }: { onAbrir: (c: ClaveDesviacion) => void }) {
  const [periodo, setPeriodo] = useState('');
  const [sucursal, setSucursal] = useState('');
  const [articulo, setArticulo] = useState('');
  const [pagina, setPagina] = useState(0);
  const [intento, setIntento] = useState(0);
  // Resultado etiquetado con la consulta que lo produjo: "cargando" = el resultado no es de la consulta actual.
  const [res, setRes] = useState<{ llave: string; datos?: PaginaDesviaciones; error?: true } | null>(null);
  const [opciones, setOpciones] = useState<OpcionesFiltros>({ periodos: [], sucursales: [] });

  // Si falla, los filtros quedan vacíos y la tabla igual funciona.
  useEffect(() => { listarFiltros().then(setOpciones).catch(() => undefined); }, []);

  const llave = JSON.stringify([periodo, sucursal, articulo, pagina, intento]);
  useEffect(() => {
    let vigente = true;
    listarDesviaciones({ periodo: periodo || undefined, sucursalId: sucursal ? Number(sucursal) : undefined, articulo, pagina, tamano: TAMANO })
      .then((datos) => vigente && setRes({ llave, datos }))
      .catch(() => vigente && setRes({ llave, error: true }));
    return () => { vigente = false; };
  }, [llave, periodo, sucursal, articulo, pagina]);
  const cargando = res?.llave !== llave;
  const error = !cargando && res?.error === true;
  const datos = res?.datos ?? null;
  const filtrado = periodo !== '' || sucursal !== '' || articulo.trim() !== '';

  const cambia = (set: (v: string) => void) => (e: { target: { value: string } }) => { set(e.target.value); setPagina(0); };
  const limpiar = () => { setPeriodo(''); setSucursal(''); setArticulo(''); setPagina(0); };
  const paginas = datos?.total != null ? Math.max(1, Math.ceil(datos.total / TAMANO)) : null;
  const maximo = Math.max(1, ...(datos?.filas ?? []).map((d) => Math.abs(d.desviacion)));

  return (
    <section aria-labelledby="t-desv" className="pt">
      <div>
        <Connector className="pt-firma" />
        <h1 id="t-desv">Desviaciones</h1>
        <p className="pt-apoyo">Gasto vigente contra presupuesto, de mayor a menor diferencia absoluta. Una desviación hacia arriba es gasto por encima de lo presupuestado.</p>
      </div>
      <form className="pt-card pt-filtros" aria-label="Filtros" onSubmit={(e) => e.preventDefault()}>
        <label className="pt-etq" htmlFor="f-mes">Mes
          <select id="f-mes" className="pt-campo" value={periodo} onChange={cambia(setPeriodo)}>
            <option value="">Todos</option>{opciones.periodos.map((p) => <option key={p}>{p}</option>)}
          </select></label>
        <label className="pt-etq" htmlFor="f-suc">Sucursal
          <select id="f-suc" className="pt-campo" value={sucursal} onChange={cambia(setSucursal)}>
            <option value="">Todas</option>{opciones.sucursales.map((s) => <option key={s.id} value={s.id}>{s.nombre}</option>)}
          </select></label>
        <label className="pt-etq" htmlFor="f-art">Artículo
          <input id="f-art" className="pt-campo" type="search" value={articulo} onChange={cambia(setArticulo)} placeholder="Código o descripción" /></label>
      </form>

      {error && (
        <div role="alert" className="pt-card pt-aviso">
          <p>No pudimos cargar las desviaciones. Revisá tu conexión e intentá de nuevo.</p>
          <button type="button" className="pt-btn pt-btn-primario" onClick={() => setIntento(intento + 1)}>Reintentar</button>
        </div>
      )}
      {cargando && !error && (
        <div className="pt-card" aria-hidden="true">
          {Array.from({ length: 6 }, (_, i) => <div key={i} className="pt-esq-fila">{Array.from({ length: 5 }, (_, j) => <div key={j} className="pt-esq" />)}</div>)}
        </div>
      )}
      <div role="status" className="pt-sr">{cargando ? 'Cargando desviaciones' : ''}</div>
      {!cargando && !error && datos && datos.filas.length === 0 && (
        <div className="pt-card pt-aviso">
          <p>No encontramos desviaciones con estos filtros. Probá con otro mes, otra sucursal o menos texto.</p>
          {filtrado && <button type="button" className="pt-btn" onClick={limpiar}>Limpiar filtros</button>}
        </div>
      )}
      {!cargando && !error && datos && datos.filas.length > 0 && (
        <div className="pt-card pt-tabla-caja">
          <table className="pt-tabla">
            <caption className="pt-sr">Desviaciones de gasto contra presupuesto. Activá una fila para ver su detalle.</caption>
            <thead><tr>
              <th scope="col">Mes</th><th scope="col">Sucursal</th><th scope="col">Artículo</th>
              <th scope="col" className="num">Gasto vigente</th><th scope="col" className="num">Presupuesto</th>
              <th scope="col" className="num">Desviación</th><th scope="col" className="num">Obs.</th>
            </tr></thead>
            <tbody>
              {datos.filas.map((d) => (
                <tr key={`${d.periodo}|${d.sucursalId}|${d.articuloId}`}>
                  <td>{d.periodo}{d.mesParcial && <span className="pt-chip pt-chip-parcial" title={MOTIVO_PARCIAL}>Mes parcial<span className="pt-sr">. {MOTIVO_PARCIAL}</span></span>}</td>
                  <td>{d.sucursalNombre}<div className="pt-sub">{d.region}</div></td>
                  <td><button type="button" className="pt-fila-btn" onClick={() => onAbrir(d)}>
                    <span className="pt-art">{d.articuloDescripcion}</span><span className="pt-cod">{d.articuloCodigo}</span>
                    <span className="pt-sr">, ver detalle</span></button></td>
                  <td className="num">{quetzales(d.gastoVigente)}</td>
                  <td className="num">{quetzales(d.presupuesto)}</td>
                  <td className="num">
                    <ChipDesviacion valor={d.desviacion} pct={d.desviacionPct} />
                    <div className={`pt-barra ${d.desviacion < 0 ? 'pt-barra-bajo' : ''}`} aria-hidden="true"><span style={{ width: `${(Math.abs(d.desviacion) / maximo) * 100}%` }} /></div>
                  </td>
                  <td className="num pt-obs">{d.observaciones}<span className="pt-sr"> observaciones</span></td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
      {!cargando && !error && datos && datos.filas.length > 0 && (
        <ul className="pt-tarjetas" aria-label="Desviaciones de gasto contra presupuesto">
          {datos.filas.map((d) => (
            <li key={`${d.periodo}|${d.sucursalId}|${d.articuloId}`}>
              <button type="button" className="pt-tarjeta" onClick={() => onAbrir(d)}>
                <span className="pt-art">{d.articuloDescripcion}</span>
                <span className="pt-cod">{d.articuloCodigo}</span>
                <span className="pt-t-desv"><ChipDesviacion valor={d.desviacion} pct={d.desviacionPct} /></span>
                <span className={`pt-barra ${d.desviacion < 0 ? 'pt-barra-bajo' : ''}`} aria-hidden="true"><span style={{ width: `${(Math.abs(d.desviacion) / maximo) * 100}%` }} /></span>
                <span className="pt-t-ctx">{d.periodo}{d.mesParcial && <span className="pt-chip pt-chip-parcial" title={MOTIVO_PARCIAL}>Mes parcial<span className="pt-sr">. {MOTIVO_PARCIAL}</span></span>}</span>
                <span className="pt-sub">{d.sucursalNombre}, {d.region}</span>
                <span className="pt-t-cifras">
                  <span><span className="pt-sub">Gasto vigente</span><span className="pt-t-v">{quetzales(d.gastoVigente)}</span></span>
                  <span><span className="pt-sub">Presupuesto</span><span className="pt-t-v">{quetzales(d.presupuesto)}</span></span>
                  <span><span className="pt-sub">Observaciones</span><span className="pt-t-v">{d.observaciones}</span></span>
                </span>
              </button>
            </li>
          ))}
        </ul>
      )}
      <div className="pt-pie">
        <span>{datos?.total != null ? `${datos.total.toLocaleString('es-GT')} desviaciones` : ''}</span>
        <nav aria-label="Paginación" className="pt-pag">
          <button type="button" className="pt-btn" disabled={pagina === 0 || cargando} onClick={() => setPagina(pagina - 1)}>Anterior</button>
          <span>Página {pagina + 1}{paginas ? ` de ${paginas}` : ''}</span>
          <button type="button" className="pt-btn" disabled={cargando || !datos?.haySiguiente} onClick={() => setPagina(pagina + 1)}>Siguiente</button>
        </nav>
      </div>
    </section>
  );
}
