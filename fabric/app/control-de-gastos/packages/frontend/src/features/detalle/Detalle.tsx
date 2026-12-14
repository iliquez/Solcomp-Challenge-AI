import { useCallback, useEffect, useRef, useState } from 'react';
import { crearObservacion, listarObservaciones, obtenerDesviacion, type ClaveDesviacion, type DesviacionConConteo, type Observacion, type PuntoSerie, serieHistorica } from '@/lib/datos';
import { SerieHistorica } from './SerieHistorica';
import '../serie.css';
import { ChipDesviacion } from '@/features/desviaciones/Desviaciones';
import { Connector } from '@/components/solcomp/Connector';
import '../pantallas.css';
import { fechaHora, fechaRelativa, MAX_TEXTO, quetzales, validarTexto } from '@/lib/formato';

export function Detalle({ clave, onVolver }: { clave: ClaveDesviacion; onVolver: () => void }) {
  const [desv, setDesv] = useState<DesviacionConConteo | null | undefined>(undefined);
  const [falloCarga, setFalloCarga] = useState(false);
  const [intento, setIntento] = useState(0);
  const [obs, setObs] = useState<Observacion[]>([]);
  const [texto, setTexto] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [exito, setExito] = useState(false);
  const [enviando, setEnviando] = useState(false);
  const [nuevoId, setNuevoId] = useState<string | null>(null);
  const areaRef = useRef<HTMLTextAreaElement>(null);

  const cargar = useCallback(async () => {
    const [d, o] = await Promise.all([obtenerDesviacion(clave), listarObservaciones(clave)]);
    setDesv(d); setObs(o);
  }, [clave]);
  useEffect(() => {
    let vigente = true;
    Promise.all([obtenerDesviacion(clave), listarObservaciones(clave)])
      .then(([d, o]) => { if (vigente) { setDesv(d); setObs(o); } })
      .catch(() => { if (vigente) setFalloCarga(true); });
    return () => { vigente = false; };
  }, [clave, intento]);

  const [serie, setSerie] = useState<PuntoSerie[] | null | 'error'>(null);
  const [intentoSerie, setIntentoSerie] = useState(0);
  const sid = desv?.sucursalId, aid = desv?.articuloId;
  useEffect(() => {
    if (sid === undefined || aid === undefined) return;
    let vigente = true;
    serieHistorica(sid, aid).then((r) => { if (vigente) setSerie(r); }).catch(() => { if (vigente) setSerie('error'); });
    return () => { vigente = false; };
  }, [sid, aid, intentoSerie]);

  async function guardar(e: React.FormEvent) {
    e.preventDefault();
    setExito(false);
    const v = validarTexto(texto);
    if (v) { setError(v); areaRef.current?.focus(); return; }
    setEnviando(true); setError(null);
    try {
      const creada = await crearObservacion({ ...clave, texto });
      setNuevoId(String(creada.id));
      setTexto(''); setExito(true);
      await cargar();
    } catch {
      setError('No pudimos guardar la observación. Intentá de nuevo.');
      areaRef.current?.focus();
    } finally { setEnviando(false); }
  }

  const volver = <button type="button" className="pt-btn" onClick={onVolver}>Volver a desviaciones</button>;
  if (falloCarga) return (
    <div role="alert" className="pt pt-card pt-aviso"><p>No pudimos cargar esta desviación. Revisá tu conexión e intentá de nuevo.</p>
      <button type="button" className="pt-btn pt-btn-primario" onClick={() => { setFalloCarga(false); setIntento(intento + 1); }}>Reintentar</button>{volver}</div>
  );
  if (desv === undefined) return <p role="status" className="pt-sr">Cargando desviación</p>;
  if (desv === null) return <div role="alert" className="pt pt-card pt-aviso"><p>No encontramos esta desviación.</p>{volver}</div>;

  const cerca = texto.length >= MAX_TEXTO * 0.9;
  const sobre = texto.length > MAX_TEXTO;
  const cifras: [string, string][] = [['Gasto vigente', quetzales(desv.gastoVigente)], ['Presupuesto', quetzales(desv.presupuesto)]];

  return (
    <section aria-labelledby="t-det" className="pt">
      <div className="pt-volver"><button type="button" className="pt-btn" onClick={onVolver}>Volver</button></div>
      <div>
        <Connector className="pt-firma" />
        <p className="pt-meta">
          <strong>{desv.periodo}</strong>
          {desv.mesParcial && <span className="pt-chip pt-chip-parcial" style={{ marginLeft: 0 }}>Mes parcial</span>}
          <span>{desv.sucursalNombre}, {desv.region}</span><span>{desv.familiaNombre}</span>
        </p>
        <h1 id="t-det" style={{ marginTop: '0.5rem' }}>{desv.articuloDescripcion}</h1>
        <p className="pt-apoyo">{desv.articuloCodigo}</p>
      </div>
      <dl className="pt-cifras">
        {cifras.map(([k, v], i) => <div key={k} className="pt-card pt-cifra" style={{ '--i': i } as React.CSSProperties}><dt>{k}</dt><dd>{v}</dd></div>)}
        <div className="pt-card pt-cifra pt-cifra-destaca" style={{ '--i': 2 } as React.CSSProperties}>
          <dt>Desviación</dt><dd>{quetzales(desv.desviacion)}</dd><ChipDesviacion valor={desv.desviacion} pct={desv.desviacionPct} /></div>
      </dl>

      <div>
        <h2>Historia de 35 meses</h2>
        {serie === null ? <div className="sh-esq" role="status" aria-label="Cargando la historia" />
          : serie === 'error' ? <div role="alert" className="pt-card pt-aviso"><p>No pudimos cargar la historia de este artículo.</p>
              <button type="button" className="pt-btn" onClick={() => { setSerie(null); setIntentoSerie(intentoSerie + 1); }}>Reintentar</button></div>
          : serie.length === 0 ? <p className="pt-apoyo" style={{ marginTop: 0 }}>Todavía no hay historia de gasto ni presupuesto para esta combinación de sucursal y artículo.</p>
          : <SerieHistorica serie={serie} periodo={desv.periodo} nombre={`${desv.articuloDescripcion} en ${desv.sucursalNombre}`} />}
      </div>

      <div>
        <h2>Historial de observaciones</h2>
        {obs.length === 0 ? <p className="pt-apoyo" style={{ marginTop: 0 }}>Todavía no hay observaciones. Registrá la primera.</p> : (
          <ul className="pt-linea">{obs.map((o) => (
            <li key={o.id} className={o.id === nuevoId ? 'pt-nuevo' : undefined}>
              <span className="quien">{o.autorNombre ?? o.autor}</span>{' '}
              <span className="cuando">{fechaRelativa(o.creadaEn)} · <time dateTime={o.creadaEn.toISOString()}>{fechaHora(o.creadaEn)}</time></span>
              <p>{o.texto}</p>
            </li>))}</ul>
        )}
      </div>

      <form onSubmit={guardar} noValidate className="pt-card pt-form" aria-labelledby="t-form">
        <h2 id="t-form" style={{ marginBottom: 0 }}>Registrá una observación</h2>
        <label htmlFor="texto-obs" className="pt-etq">Escribí qué pasó</label>
        <textarea id="texto-obs" ref={areaRef} rows={4} value={texto} onChange={(e) => { setTexto(e.target.value); setExito(false); }}
          aria-invalid={error ? true : undefined} aria-describedby="ayuda-obs error-obs" className="pt-campo" />
        <p id="ayuda-obs" className={`pt-cont ${sobre ? 'pt-cont-sobre' : cerca ? 'pt-cont-cerca' : ''}`}>
          {texto.length.toLocaleString('es-GT')}/{MAX_TEXTO.toLocaleString('es-GT')}<span className="pt-sr"> caracteres</span></p>
        <p id="error-obs" role="alert" className="pt-err">{error}</p>
        <p role="status" aria-live="polite" className="pt-ok">{exito ? 'Listo, guardamos tu observación.' : ''}</p>
        <button type="submit" disabled={enviando} className="pt-btn pt-btn-primario">{enviando ? 'Guardando…' : 'Guardar observación'}</button>
      </form>
    </section>
  );
}
