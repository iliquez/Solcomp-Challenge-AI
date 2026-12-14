import { useEffect, useRef, useState, type KeyboardEvent } from 'react';
import { Detalle } from '@/features/detalle/Detalle';
import { Desviaciones } from '@/features/desviaciones/Desviaciones';
import { Prioridades } from '@/features/prioridades/Prioridades';
import { MapaCalor } from '@/features/calor/MapaCalor';
import { CircuitMotif } from '@/components/solcomp/CircuitMotif';
import { Logo } from '@/components/solcomp/Logo';
import { ThemeToggle } from '@/components/theme-toggle';
import type { ClaveDesviacion } from '@/lib/datos';
import './features/pestanas.css';

const PESTANAS = [{ id: 'desviaciones', texto: 'Desviaciones' }, { id: 'prioridades', texto: 'Prioridades' }, { id: 'mapa', texto: 'Mapa' }] as const;
type Pestana = (typeof PESTANAS)[number]['id'];

function App() {
  const [clave, setClave] = useState<ClaveDesviacion | null>(null);
  const [activa, setActiva] = useState<Pestana>('desviaciones');
  // Las pestanas visitadas siguen montadas (ocultas) para conservar filtros al volver del detalle.
  const [visitadas, setVisitadas] = useState<Pestana[]>(['desviaciones']);
  const scroll = useRef(0);
  const volviendo = useRef(false);

  const ir = (id: Pestana) => { setActiva(id); setVisitadas((v) => (v.includes(id) ? v : [...v, id])); };
  const abrir = (c: ClaveDesviacion) => { scroll.current = window.scrollY; setClave({ periodo: c.periodo, sucursalId: c.sucursalId, articuloId: c.articuloId }); window.scrollTo(0, 0); };
  const volver = () => { volviendo.current = true; setClave(null); };
  useEffect(() => { if (!clave && volviendo.current) { volviendo.current = false; window.scrollTo(0, scroll.current); } }, [clave]);

  const teclas = (e: KeyboardEvent<HTMLButtonElement>, i: number) => {
    const d = e.key === 'ArrowRight' ? 1 : e.key === 'ArrowLeft' ? -1 : 0;
    if (!d) return;
    e.preventDefault();
    const sig = PESTANAS[(i + d + PESTANAS.length) % PESTANAS.length].id;
    ir(sig);
    document.getElementById(`tab-${sig}`)?.focus();
  };

  return (
    <div className="min-h-full bg-[var(--sc-bg)] text-[var(--sc-text)]">
      <header className="sc-header relative overflow-hidden border-b border-[var(--sc-border)] bg-[var(--sc-surface)]">
        <CircuitMotif className="absolute right-0 top-0 hidden h-full w-auto max-w-[60%] min-[480px]:block" />
        <div className="relative mx-auto flex max-w-7xl items-center gap-3 px-4 py-2.5 sm:gap-5 sm:px-10 sm:py-3.5">
          <Logo width={124} className="h-auto w-[92px] sm:w-[124px]" />
          <span aria-hidden="true" className="hidden h-7 w-px bg-[var(--sc-border-strong)] sm:block" />
          <span className="hidden text-xs font-semibold uppercase tracking-[0.16em] text-[var(--sc-accent-ink)] sm:inline">Control de gastos</span>
          <div className="ml-auto">
            <ThemeToggle />
          </div>
        </div>
        {!clave && (
          <div className="relative mx-auto max-w-7xl px-4 sm:px-10">
            <div role="tablist" aria-label="Secciones" className="nv-tabs">
              {PESTANAS.map((p, i) => (
                <button key={p.id} id={`tab-${p.id}`} type="button" role="tab" aria-selected={activa === p.id} aria-controls={`panel-${p.id}`}
                  tabIndex={activa === p.id ? 0 : -1} className="nv-tab" onClick={() => ir(p.id)} onKeyDown={(e) => teclas(e, i)}>{p.texto}</button>
              ))}
            </div>
          </div>
        )}
      </header>
      <main className="sc-main mx-auto max-w-7xl px-4 py-6 sm:px-10 sm:py-14">
        {clave && <Detalle clave={clave} onVolver={volver} />}
        {PESTANAS.map((p) => visitadas.includes(p.id) && (
          <div key={p.id} id={`panel-${p.id}`} role="tabpanel" aria-labelledby={`tab-${p.id}`} hidden={!!clave || activa !== p.id}>
            {p.id === 'desviaciones' && <Desviaciones onAbrir={abrir} />}
            {p.id === 'prioridades' && <Prioridades onAbrir={abrir} />}
            {p.id === 'mapa' && <MapaCalor onAbrir={abrir} />}
          </div>
        ))}
      </main>
    </div>
  );
}

export default App;
