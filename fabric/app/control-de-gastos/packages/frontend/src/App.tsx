import { useState } from 'react';
import { Detalle } from '@/features/detalle/Detalle';
import { Desviaciones } from '@/features/desviaciones/Desviaciones';
import { CircuitMotif } from '@/components/solcomp/CircuitMotif';
import { Connector } from '@/components/solcomp/Connector';
import { Logo } from '@/components/solcomp/Logo';
import { ThemeToggle } from '@/components/theme-toggle';
import type { ClaveDesviacion } from '@/lib/datos';

function App() {
  const [clave, setClave] = useState<ClaveDesviacion | null>(null);
  return (
    <div className="min-h-full bg-[var(--sc-bg)] text-[var(--sc-text)]">
      <header className="sc-header relative overflow-hidden border-b border-[var(--sc-border)] bg-[var(--sc-surface)]">
        <CircuitMotif className="absolute right-0 top-0 h-full w-auto max-w-[60%]" />
        <div className="relative mx-auto flex max-w-7xl flex-wrap items-center gap-x-8 gap-y-4 px-6 py-5 sm:px-10">
          <Logo width={132} />
          <Connector className="hidden md:inline-flex" />
          <h1 className="text-2xl font-extrabold leading-none sm:text-3xl">Control de gastos</h1>
          <div className="ml-auto">
            <ThemeToggle />
          </div>
        </div>
      </header>
      <main className="sc-main mx-auto max-w-7xl px-6 py-10 sm:px-10 sm:py-14">
        {clave ? <Detalle clave={clave} onVolver={() => setClave(null)} /> : <Desviaciones onAbrir={(c) => setClave({ periodo: c.periodo, sucursalId: c.sucursalId, articuloId: c.articuloId })} />}
      </main>
    </div>
  );
}

export default App;
