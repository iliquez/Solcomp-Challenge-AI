import { memo, useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState, type KeyboardEvent, type PointerEvent as RPointerEvent } from 'react';
import { matrizCalor, type CeldaCalor } from '@/lib/datos';
import { porcentaje, quetzales } from '@/lib/formato';
import { Connector } from '@/components/solcomp/Connector';
import { ANG_INI, colorCss, construirMatriz, geometriaBarra, limitarAngulo, moverCelda, proyectar, puntos, tonoDesviacion, topDesviaciones, type Pos } from './calor.logica';
import '../pantallas.css';
import '../calor.css';

const ESC = 16;       // px por unidad de terreno
const SEP_Y = 2;      // separación entre sucursales (un mes mide 1)
const H_MAX = 120;    // px de la barra más alta
const PASO = 2;       // grados: el terreno se redibuja en pasos discretos
const mes = (p: string) => new Intl.DateTimeFormat('es-GT', { month: 'short', year: 'numeric', timeZone: 'UTC' }).format(new Date(`${p}-01T00:00:00Z`));
const prefiereQuieto = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches;

const Flecha = ({ sobre }: { sobre: boolean }) => (
  <svg viewBox="0 0 12 12" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
    {sobre ? <path d="M6 10V2M2.5 5.5 6 2l3.5 3.5" /> : <path d="M6 2v8M2.5 6.5 6 10l3.5-3.5" />}
  </svg>
);
const textoDesv = (c: CeldaCalor) => `${c.desviacion >= 0 ? 'sobre' : 'bajo'} el presupuesto por ${quetzales(Math.abs(c.desviacion))} (${porcentaje(c.desviacionPct)})`;

// Contrato con App: `onAbrir` queda reservado (la matriz es por sucursal y mes, sin artículo); hoy no se usa.
type Props = { onAbrir?: (c: { periodo: string; sucursalId: number; articuloId: number }) => void };

const Barra = memo(function Barra({ i, cls, color, parcial }: { i: number; cls: string; color: string; parcial: boolean }) {
  return (
    <g className={cls} data-i={i} style={{ ['--c' as string]: color }}>
      <polygon /><polygon /><polygon className="cc-sup" />
      {parcial && <polygon className="cc-raya-poly" />}
    </g>
  );
});

export function MapaCalor(props: Props) {
  void props; // onAbrir reservado
  const [res, setRes] = useState<{ datos?: CeldaCalor[]; error?: true } | null>(null);
  const [intento, setIntento] = useState(0);
  useEffect(() => {
    let vigente = true;
    matrizCalor().then((datos) => vigente && setRes({ datos })).catch(() => vigente && setRes({ error: true }));
    return () => { vigente = false; };
  }, [intento]);

  if (!res) return <Marco><div className="pt-card cc-esq" aria-busy="true" aria-label="Cargando el mapa de gasto">{Array.from({ length: 48 }, (_, i) => <span key={i} />)}</div></Marco>;
  if (res.error) return <Marco><div role="alert" className="pt-card pt-aviso"><p>No pudimos cargar el mapa de gasto. Revisá tu conexión e intentá de nuevo.</p>
    <button type="button" className="pt-btn pt-btn-primario" onClick={() => { setRes(null); setIntento(intento + 1); }}>Reintentar</button></div></Marco>;
  if (!res.datos?.length) return <Marco><p className="pt-card pt-aviso">Todavía no hay gasto cargado para dibujar el mapa.</p></Marco>;
  return <Marco><Terreno datos={res.datos} /></Marco>;
}

function Marco({ children }: { children: React.ReactNode }) {
  return (
    <section aria-labelledby="t-calor" className="pt">
      <div>
        <Connector className="pt-firma" />
        <h1 id="t-calor">Mapa de gasto</h1>
        <p className="pt-apoyo">Cada barra es una sucursal en un mes: la altura es el gasto y el color dice si estuvo arriba o abajo del presupuesto.</p>
      </div>
      {children}
    </section>
  );
}

function Terreno({ datos }: { datos: CeldaCalor[] }) {
  const m = useMemo(() => construirMatriz(datos), [datos]);
  const nf = m.sucursales.length, nc = m.periodos.length;
  const items = useMemo(() => m.celdas.flatMap((fila, f) => fila.flatMap((c, col) => (c ? [{ c, f, col }] : []))), [m]);
  const maxGasto = useMemo(() => Math.max(1, ...datos.map((d) => d.gastoVigente)), [datos]);
  const regiones = useMemo(() => [...new Set(m.sucursales.map((s) => s.region))], [m]);
  const top = useMemo(() => topDesviaciones(datos, 5), [datos]);

  const [region, setRegion] = useState('');
  const [mesSel, setMesSel] = useState('');
  const [sel, setSel] = useState<Pos | null>(null);
  const [fija, setFija] = useState<Pos | null>(null);
  const [aviso, setAviso] = useState('');
  const [zoom, setZoom] = useState(1);
  const [verTabla, setVerTabla] = useState(false);

  const ang = useRef(ANG_INI), pintado = useRef(NaN), pendiente = useRef(0), anim = useRef(0), orden = useRef<number[]>([]);
  const gs = useRef<SVGGElement[]>([]);
  const sueloRef = useRef<SVGPolygonElement>(null), grupoRef = useRef<SVGGElement>(null), lienzoRef = useRef<HTMLDivElement>(null);

  const R = Math.hypot(nc / 2, (nf * SEP_Y) / 2) + 1;
  const bx = R * Math.SQRT2 * Math.cos(Math.PI / 6) * ESC, by = R * Math.SQRT2 * 0.5 * ESC;
  const viewBox = `${-bx} ${-by - H_MAX} ${2 * bx} ${2 * by + H_MAX}`;

  // Pinta el terreno para el ángulo actual tocando solo atributos y el orden del DOM (sin re-render de React).
  const pintar = useCallback((forzar = false) => {
    const a = Math.round(ang.current / PASO) * PASO;
    if (!forzar && a === pintado.current) return;
    pintado.current = a;
    const prof: [number, number][] = [];
    items.forEach(({ c, f, col }, i) => {
      const g = gs.current[i];
      if (!g) return;
      const h = Math.max(0.6, (c.gastoVigente / maxGasto) * H_MAX);
      const b = geometriaBarra(col - (nc - 1) / 2, (f - (nf - 1) / 2) * SEP_Y, 0.4, 0.4 * SEP_Y, h, a, ESC);
      const [p0, p1, sup, raya] = g.children as unknown as SVGPolygonElement[];
      for (const [k, p] of [p0, p1].entries()) {
        const l = b.lados[k];
        p.setAttribute('points', l ? puntos(l.pts) : '');
        p.setAttribute('class', l ? (l.izq ? 'cc-izq' : 'cc-der') : '');
      }
      sup.setAttribute('points', puntos(b.sup));
      raya?.setAttribute('points', puntos(b.sup));
      prof.push([i, b.prof]);
    });
    prof.sort((p, q) => p[1] - q[1]);
    const nuevo = prof.map(([i]) => i);
    if (nuevo.some((v, k) => v !== orden.current[k])) {
      orden.current = nuevo;
      const pa = grupoRef.current;
      nuevo.forEach((i) => gs.current[i] && pa?.appendChild(gs.current[i]));
    }
    const esq = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([x, y]) => { const p = proyectar(x * (nc / 2 + 0.5), y * ((nf * SEP_Y) / 2 + 0.5), 0, a, ESC); return `${p.sx.toFixed(1)},${p.sy.toFixed(1)}`; });
    sueloRef.current?.setAttribute('points', esq.join(' '));
  }, [items, maxGasto, nc, nf]);

  useLayoutEffect(() => {
    gs.current = Array.from(grupoRef.current?.querySelectorAll<SVGGElement>('g[data-i]') ?? []);
    orden.current = [];
    pintar(true);
  }, [pintar]);

  const pedir = useCallback(() => {
    if (pendiente.current) return;
    pendiente.current = requestAnimationFrame(() => { pendiente.current = 0; pintar(); });
  }, [pintar]);
  useEffect(() => () => { cancelAnimationFrame(pendiente.current); cancelAnimationFrame(anim.current); }, []);

  // Giro animado (botones / inercia); con movimiento reducido salta directo.
  const irA = useCallback((destino: number) => {
    cancelAnimationFrame(anim.current);
    const fin = limitarAngulo(destino);
    if (prefiereQuieto()) { ang.current = fin; pedir(); return; }
    const ini = ang.current, t0 = performance.now();
    const paso = (t: number) => {
      const k = Math.min(1, (t - t0) / 200);
      ang.current = ini + (fin - ini) * (1 - (1 - k) ** 3);
      pintar();
      if (k < 1) anim.current = requestAnimationFrame(paso);
    };
    anim.current = requestAnimationFrame(paso);
  }, [pedir, pintar]);

  // Arrastre horizontal: gira; el vertical lo deja a la página (touch-action: pan-y).
  const arr = useRef<{ x: number; a0: number; vivo: boolean; ult: number; v: number; t: number } | null>(null);
  const movido = useRef(false);
  const abajo = (e: RPointerEvent) => { cancelAnimationFrame(anim.current); arr.current = { x: e.clientX, a0: ang.current, vivo: false, ult: e.clientX, v: 0, t: e.timeStamp }; };
  const mueve = (e: RPointerEvent<HTMLDivElement>) => {
    const d = arr.current;
    if (!d) return;
    if (!d.vivo && Math.abs(e.clientX - d.x) > 6) { d.vivo = true; movido.current = true; e.currentTarget.setPointerCapture(e.pointerId); }
    if (!d.vivo) return;
    d.v = (e.clientX - d.ult) / Math.max(1, e.timeStamp - d.t); d.ult = e.clientX; d.t = e.timeStamp;
    ang.current = limitarAngulo(d.a0 + (e.clientX - d.x) * 0.4);
    pedir();
  };
  const suelta = () => {
    const d = arr.current; arr.current = null;
    if (!d?.vivo) return;
    setTimeout(() => { movido.current = false; }, 0);
    if (!prefiereQuieto() && Math.abs(d.v) > 0.1) irA(ang.current + d.v * 0.4 * 120); // inercia corta
  };

  useEffect(() => { // Ctrl + rueda acerca; sin Ctrl la rueda sigue desplazando la página
    const el = lienzoRef.current;
    if (!el) return;
    const f = (e: WheelEvent) => { if (!e.ctrlKey && !e.metaKey) return; e.preventDefault(); setZoom((z) => Math.min(3, Math.max(1, z * (e.deltaY < 0 ? 1.15 : 1 / 1.15)))); };
    el.addEventListener('wheel', f, { passive: false });
    return () => el.removeEventListener('wheel', f);
  }, []);

  const posDe = (t: EventTarget) => {
    const i = Number((t as Element).closest?.('[data-i]')?.getAttribute('data-i'));
    return Number.isNaN(i) ? null : { fila: items[i].f, col: items[i].col };
  };
  const activa = sel ?? fija;
  const celdaAct = activa ? m.celdas[activa.fila]?.[activa.col] : undefined;
  const suc = activa ? m.sucursales[activa.fila] : undefined;

  const teclado = (e: KeyboardEvent) => {
    if (e.key === 'Enter') { if (sel) { setFija(sel); e.preventDefault(); } return; }
    if (!e.key.startsWith('Arrow')) return;
    e.preventDefault();
    const n = moverCelda(sel ?? fija ?? { fila: 0, col: nc - 1 }, e.key, nf, nc);
    setSel(n);
    const c = m.celdas[n.fila][n.col];
    setAviso(c ? `${c.sucursalNombre}, ${mes(c.periodo)}: gasto ${quetzales(c.gastoVigente)}, ${textoDesv(c)}` : '');
  };

  const clase = (c: CeldaCalor, f: number, col: number) => {
    const p = activa;
    return ['cc-barra',
      region && c.region !== region ? 'cc-dim' : mesSel && c.periodo !== mesSel ? 'cc-dim-suave' : '',
      p && p.fila === f && p.col === col ? 'cc-act' : p && (p.fila === f || p.col === col) ? 'cc-eje' : ''].filter(Boolean).join(' ');
  };
  const resumen = `Terreno isométrico de ${nf} sucursales por ${nc} meses. La altura es el gasto vigente y el color la desviación contra el presupuesto. Los datos completos están en la tabla "Ver los datos".`;
  const enfocar = (c: CeldaCalor) => {
    const p = { fila: m.sucursales.findIndex((s) => s.id === c.sucursalId), col: m.periodos.indexOf(c.periodo) };
    setRegion(''); setSel(p); setFija(p);
  };

  return (
    <>
      <div className="pt-card cc-filtros">
        <div role="radiogroup" aria-labelledby="cc-reg">
          <p className="cc-lbl" id="cc-reg">Región</p>
          <div className="cc-seg">
            {['', ...regiones].map((r) => (
              <button key={r || 'todas'} type="button" role="radio" aria-checked={region === r} className="pt-btn" onClick={() => setRegion(r)}>{r || 'Todas'}</button>
            ))}
          </div>
        </div>
        <label className="pt-etq" htmlFor="cc-mes">Mes
          <select id="cc-mes" className="pt-campo" value={mesSel} onChange={(e) => setMesSel(e.target.value)}>
            <option value="">Todos</option>{m.periodos.map((p) => <option key={p} value={p}>{mes(p)}</option>)}
          </select></label>
      </div>

      <div className="pt-card cc-lienzo-caja">
        <div className="cc-barra-tools">
          <div className="cc-grupo" role="group" aria-label="Girar la vista">
            <button type="button" className="pt-btn cc-ctrl" aria-label="Girar a la izquierda" onClick={() => irA(ang.current - 15)}>
              <svg viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M12 4 6 10l6 6" /></svg></button>
            <button type="button" className="pt-btn cc-ctrl" aria-label="Girar a la derecha" onClick={() => irA(ang.current + 15)}>
              <svg viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="m8 4 6 6-6 6" /></svg></button>
          </div>
          <div className="cc-grupo" role="group" aria-label="Acercar">
            <button type="button" className="pt-btn cc-ctrl" aria-label="Alejar" disabled={zoom <= 1} onClick={() => setZoom((z) => Math.max(1, z / 1.25))}>-</button>
            <button type="button" className="pt-btn cc-ctrl" aria-label="Acercar" disabled={zoom >= 3} onClick={() => setZoom((z) => Math.min(3, z * 1.25))}>+</button>
          </div>
          <button type="button" className="pt-btn" onClick={() => { setZoom(1); irA(ANG_INI); }}>Restablecer vista</button>
        </div>

        <div ref={lienzoRef} className="cc-lienzo" role="img" aria-label={resumen} tabIndex={0}
          onKeyDown={teclado} onPointerDown={abajo} onPointerMove={mueve} onPointerUp={suelta} onPointerCancel={suelta}
          onPointerOver={(e) => { if (e.pointerType === 'mouse' && !arr.current?.vivo) { const p = posDe(e.target); if (p) setSel(p); } }}
          onPointerLeave={(e) => { if (e.pointerType === 'mouse') setSel(null); }}
          onClick={(e) => { if (movido.current) return; const p = posDe(e.target); if (p) { setSel(p); setFija(p); } }}>
          <svg className="cc-svg" viewBox={viewBox} style={{ width: `${zoom * 100}%`, minWidth: '640px' }} aria-hidden="true" focusable="false">
            <defs><pattern id="cc-raya" width="6" height="6" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><line className="cc-raya-l" x1="0" y1="0" x2="0" y2="6" /></pattern></defs>
            <polygon ref={sueloRef} className="cc-suelo" />
            <g ref={grupoRef}>
              {items.map(({ c, f, col }, i) => <Barra key={`${c.sucursalId}|${c.periodo}`} i={i} cls={clase(c, f, col)} color={colorCss(tonoDesviacion(c.desviacionPct))} parcial={c.mesParcial} />)}
            </g>
          </svg>
        </div>
        <p className="pt-sub" style={{ margin: 0 }}>Arrastrá para girar, o usá los botones. Con teclado, enfocá el mapa y movete con las flechas; Enter fija la barra. Los meses van a lo largo y las sucursales, agrupadas por región, a lo ancho.</p>
        <div className="pt-sr" aria-live="polite">{aviso}</div>

        <ul className="cc-leyenda" aria-label="Leyenda">
          <li><span className="cc-chip-color" style={{ background: colorCss(tonoDesviacion(0.5)) }} /><span className="cc-chip-color" style={{ background: colorCss(tonoDesviacion(0.12)) }} /><Flecha sobre /> Sobre el presupuesto (más intenso, más desviación)</li>
          <li><span className="cc-chip-color" style={{ background: colorCss(tonoDesviacion(0)) }} /> Cerca del presupuesto (menos de 3 %)</li>
          <li><span className="cc-chip-color" style={{ background: colorCss(tonoDesviacion(-0.12)) }} /><span className="cc-chip-color" style={{ background: colorCss(tonoDesviacion(-0.5)) }} /><Flecha sobre={false} /> Bajo el presupuesto</li>
          <li><span className="cc-chip-color cc-chip-raya" /> Mes parcial ({mes(datos.find((d) => d.mesParcial)?.periodo ?? '2026-11')}): solo tiene algunos días cargados</li>
          <li>Altura: gasto vigente; la más alta es {quetzales(maxGasto)}</li>
        </ul>

        <div className="cc-tarjeta" aria-live="off">
          {celdaAct && suc ? (
            <>
              <h2>{suc.nombre} · {mes(celdaAct.periodo)}{celdaAct.mesParcial ? ' (mes parcial)' : ''}</h2>
              <dl>
                <div><dt>Región</dt><dd>{suc.region}</dd></div>
                <div><dt>Gasto vigente</dt><dd>{quetzales(celdaAct.gastoVigente)}</dd></div>
                <div><dt>Presupuesto</dt><dd>{quetzales(celdaAct.presupuesto)}</dd></div>
                <div><dt>Desviación</dt><dd><span className={`pt-chip ${celdaAct.desviacion >= 0 ? 'pt-chip-sobre' : 'pt-chip-bajo'}`}><Flecha sobre={celdaAct.desviacion >= 0} />{quetzales(Math.abs(celdaAct.desviacion))} ({porcentaje(celdaAct.desviacionPct)})<span className="pt-sr">, {celdaAct.desviacion >= 0 ? 'sobre' : 'bajo'} el presupuesto</span></span></dd></div>
              </dl>
            </>
          ) : <p className="cc-vacio">Pasá el cursor sobre una barra, tocala o usá las flechas para ver sucursal, mes, gasto y presupuesto.</p>}
        </div>
      </div>

      <section className="pt-card cc-top" aria-labelledby="cc-top-t">
        <h2 id="cc-top-t">Meses más fuera de presupuesto</h2>
        <p className="pt-sub" style={{ margin: 0 }}>Las cinco mayores desviaciones hacia arriba, sin contar el mes parcial. Tocá una para verla en el mapa.</p>
        <ol>
          {top.map((c) => (
            <li key={`${c.sucursalId}|${c.periodo}`}>
              <button type="button" className="pt-btn" onClick={() => enfocar(c)}>
                <span>{c.sucursalNombre} · {mes(c.periodo)}</span>
                <span className="pt-chip pt-chip-sobre"><Flecha sobre />{quetzales(c.desviacion)}<span className="pt-sr">, sobre el presupuesto</span></span>
              </button>
            </li>
          ))}
        </ol>
      </section>

      <details className="pt-card cc-datos" onToggle={(e) => setVerTabla(e.currentTarget.open)}>
        <summary>Ver los datos</summary>
        {verTabla && (
          <div className="cc-tabla-caja" tabIndex={0} role="region" aria-label="Tabla de gasto por sucursal y mes">
            <table className="cc-tabla">
              <caption>Gasto vigente y desviación contra el presupuesto, por sucursal y mes.</caption>
              <thead><tr><th scope="col">Sucursal</th>{m.periodos.map((p) => <th key={p} scope="col">{mes(p)}</th>)}</tr></thead>
              <tbody>
                {m.sucursales.map((s, f) => (
                  <tr key={s.id}>
                    <th scope="row">{s.nombre} ({s.region})</th>
                    {m.celdas[f].map((c, k) => <td key={m.periodos[k]}>{c ? `${quetzales(c.gastoVigente)} (${c.desviacion >= 0 ? 'sobre' : 'bajo'} ${quetzales(Math.abs(c.desviacion))})` : '-'}</td>)}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </details>
    </>
  );
}


