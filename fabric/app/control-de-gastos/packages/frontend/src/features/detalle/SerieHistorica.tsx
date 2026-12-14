import { useId, useRef, useState } from 'react';
import type { PuntoSerie } from '@/lib/datos';
import { quetzales } from '@/lib/formato';
import { abreviar, derivados, escalaX, escalaY, indicesEtiqueta, marcasY, MESES, moverIndice } from './serie.logica';
import '../serie.css';

const W = 640, H = 240, M = { t: 14, r: 14, b: 30, l: 58 };
const iw = W - M.l - M.r, ih = H - M.t - M.b;
const etiquetaMes = (p: string) => `${MESES[+p.slice(5) - 1]} ${p.slice(0, 4)}`;

export function SerieHistorica({ serie, periodo, nombre }: { serie: PuntoSerie[]; periodo: string; nombre: string }) {
  const n = serie.length;
  const inicial = Math.max(0, serie.findIndex((p) => p.periodo === periodo));
  const [activo, setActivo] = useState(inicial);
  const svgRef = useRef<SVGSVGElement>(null);
  const uid = useId();
  const d = derivados(serie);
  const marcas = marcasY(Math.max(...serie.map((p) => Math.max(p.gasto, p.presupuesto))));
  const tope = marcas[marcas.length - 1];
  const X = (i: number) => M.l + escalaX(i, n, iw), Y = (v: number) => M.t + escalaY(v, tope, ih);
  const linea = (k: 'gasto' | 'presupuesto') => serie.map((p, i) => `${i ? 'L' : 'M'}${X(i).toFixed(1)} ${Y(p[k]).toFixed(1)}`).join('');
  const area = `${linea('gasto')}L${X(n - 1)} ${Y(0)}L${X(0)} ${Y(0)}Z`;
  // Area de exceso: por tramos, con interseccion lineal en los cruces.
  const exceso: string[] = [];
  for (let i = 0; i < n - 1; i++) {
    const a = serie[i].desviacion, b = serie[i + 1].desviacion;
    if (a <= 0 && b <= 0) continue;
    const u = a / (a - b); // cruce de la desviacion con cero
    const t = a > 0 && b > 0 ? [0, 1] : a > 0 ? [0, u] : [u, 1];
    const pts = (k: 'gasto' | 'presupuesto') => t.map((u) => [X(i + u), Y(serie[i][k] + (serie[i + 1][k] - serie[i][k]) * u)]);
    const g = pts('gasto'), p = pts('presupuesto').reverse();
    exceso.push('M' + [...g, ...p].map(([x, y]) => `${x.toFixed(1)} ${y.toFixed(1)}`).join('L') + 'Z');
  }
  const ult = serie[n - 1], parcial = ult.mesParcial;
  const p = serie[activo], marcaPer = serie.findIndex((q) => q.periodo === periodo);

  const desdePuntero = (e: React.PointerEvent) => {
    const r = svgRef.current!.getBoundingClientRect();
    const x = ((e.clientX - r.left) / r.width) * W - M.l;
    setActivo(Math.min(n - 1, Math.max(0, Math.round((x / iw) * (n - 1)))));
  };
  const alMover = (e: React.PointerEvent) => { if (e.pointerType === 'mouse' || e.buttons) desdePuntero(e); };
  const mayor = serie.filter((q) => q.desviacion > 0).sort((a, b) => b.desviacion - a.desviacion)[0];
  const resumen = `Gasto y presupuesto de ${nombre} de ${serie[0].periodo} a ${ult.periodo}; en ${periodo} el gasto fue ${quetzales(serie[marcaPer]?.gasto ?? 0)} contra ${quetzales(serie[marcaPer]?.presupuesto ?? 0)} de presupuesto${mayor ? `; el mayor exceso fue de ${quetzales(mayor.desviacion)} en ${mayor.periodo}` : ''}.`;
  const tipX = ((X(activo) / W) * 100);

  return (
    <div className="sh">
      <ul className="sh-datos">
        <li>Meses sobre presupuesto: <strong>{d.mesesSobre} de {d.total}</strong></li>
        <li>Mayor exceso: <strong>{d.mayor ? `${quetzales(d.mayor.desviacion)} en ${d.mayor.periodo}` : 'ninguno'}</strong></li>
        <li title="Compara el promedio de desviación de los últimos 6 meses completos con los 6 anteriores; cambia si la diferencia pasa del 5 % del presupuesto.">
          Tendencia últimos 6 meses: <strong>{d.tendencia}</strong></li>
      </ul>
      <ul className="sh-leyenda" aria-hidden="true">
        <li><i className="sh-k sh-k-gasto" />Gasto vigente</li><li><i className="sh-k sh-k-pres" />Presupuesto</li><li><i className="sh-k sh-k-exc" />Sobre presupuesto</li>
      </ul>
      <div className="sh-caja">
        <svg ref={svgRef} viewBox={`0 0 ${W} ${H}`} role="img" aria-label={resumen} tabIndex={0} className="sh-svg"
          onPointerDown={desdePuntero} onPointerMove={alMover}
          onKeyDown={(e) => { const j = moverIndice(activo, n, e.key); if (j !== activo || e.key.startsWith('Arrow')) { e.preventDefault(); setActivo(j); } }}>
          <defs><clipPath id={`${uid}c`}><rect x={M.l} y={M.t} width={iw} height={ih + 1} /></clipPath></defs>
          {marcas.map((v) => (<g key={v}><line className="sh-rej" x1={M.l} x2={W - M.r} y1={Y(v)} y2={Y(v)} />
            <text className="sh-txt" x={M.l - 8} y={Y(v)} textAnchor="end" dominantBaseline="middle">{abreviar(v)}</text></g>))}
          {indicesEtiqueta(serie).map((i) => { const q = serie[i].periodo; return (<g key={q}>
            <text className="sh-txt" x={X(i)} y={H - 14} textAnchor="middle">{MESES[+q.slice(5) - 1]}</text>
            {q.endsWith('-01') && <text className="sh-txt sh-anio" x={X(i)} y={H - 2} textAnchor="middle">{q.slice(0, 4)}</text>}</g>); })}
          <g clipPath={`url(#${uid}c)`}>
            <path d={area} className="sh-area" /><path d={exceso.join('')} className="sh-exc" />
            <path d={linea('presupuesto')} className="sh-pres" /><path d={linea('gasto')} className="sh-gasto" />
          </g>
          {parcial && <g><circle cx={X(n - 1)} cy={Y(ult.gasto)} r="4.5" className="sh-hueco" />
            <text className="sh-txt sh-parcial" x={X(n - 1)} y={Math.max(M.t + 10, Y(ult.gasto) - 10)} textAnchor="end">mes parcial</text></g>}
          {marcaPer >= 0 && <line className="sh-ref" x1={X(marcaPer)} x2={X(marcaPer)} y1={M.t} y2={M.t + ih} />}
          {marcaPer >= 0 && <circle cx={X(marcaPer)} cy={Y(serie[marcaPer].gasto)} r="5" className="sh-pto" />}
          <line className="sh-cursor" x1={X(activo)} x2={X(activo)} y1={M.t} y2={M.t + ih} />
          <circle cx={X(activo)} cy={Y(p.gasto)} r="4" className="sh-cur-g" /><circle cx={X(activo)} cy={Y(p.presupuesto)} r="3.5" className="sh-cur-p" />
        </svg>
        <div className="sh-tip" style={{ left: `clamp(5.5rem, ${tipX}%, calc(100% - 5.5rem))` }} aria-hidden="true">
          <strong>{etiquetaMes(p.periodo)}{p.mesParcial ? ' (parcial)' : ''}</strong>
          <span>Gasto {quetzales(p.gasto)}</span><span>Presupuesto {quetzales(p.presupuesto)}</span><span>Desviación {quetzales(p.desviacion)}</span>
        </div>
      </div>
      <p className="sh-pista">Tocá la gráfica o usá las flechas para ver otro mes.</p>
      <p className="pt-sr" role="status" aria-live="polite">{`${etiquetaMes(p.periodo)}: gasto ${quetzales(p.gasto)}, presupuesto ${quetzales(p.presupuesto)}, desviación ${quetzales(p.desviacion)}`}</p>
      <details className="sh-tabla">
        <summary>Ver los datos</summary>
        <div className="sh-scroll"><table><caption className="pt-sr">Gasto, presupuesto y desviación por mes</caption>
          <thead><tr><th scope="col">Mes</th><th scope="col">Gasto</th><th scope="col">Presupuesto</th><th scope="col">Desviación</th></tr></thead>
          <tbody>{serie.map((q) => <tr key={q.periodo}><th scope="row">{q.periodo}{q.mesParcial ? ' (parcial)' : ''}</th><td>{quetzales(q.gasto)}</td><td>{quetzales(q.presupuesto)}</td><td>{quetzales(q.desviacion)}</td></tr>)}</tbody></table></div>
      </details>
    </div>
  );
}
