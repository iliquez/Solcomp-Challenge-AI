import { Monitor, Moon, Sun, type LucideIcon } from 'lucide-react';

import { useTheme } from '@/hooks/theme.context';
import type { ThemePreference } from '@/hooks/use-theme';

const OPCIONES: { valor: ThemePreference; etiqueta: string; Icono: LucideIcon }[] = [
  { valor: 'light', etiqueta: 'Tema claro', Icono: Sun },
  { valor: 'dark', etiqueta: 'Tema oscuro', Icono: Moon },
  { valor: 'system', etiqueta: 'Tema del sistema', Icono: Monitor },
];

/** Control segmentado de 3 opciones: cada boton anuncia su estado con aria-pressed y se opera con Tab/Enter/Espacio. */
export function ThemeToggle() {
  const { preference, setPreference } = useTheme();
  return (
    <div
      role="group"
      aria-label="Apariencia"
      className="sc-themed inline-flex gap-1 rounded-full border border-[var(--sc-border-strong)] bg-[var(--sc-surface)] p-1"
    >
      {OPCIONES.map(({ valor, etiqueta, Icono }) => {
        const activo = preference === valor;
        return (
          <button
            key={valor}
            type="button"
            aria-label={etiqueta}
            aria-pressed={activo}
            title={etiqueta}
            onClick={() => setPreference(valor)}
            className={`inline-flex size-11 items-center justify-center rounded-full ${
              activo
                ? 'bg-[var(--sc-accent)] text-[var(--sc-on-accent)]'
                : 'text-[var(--sc-text-muted)] [@media(hover:hover)_and_(pointer:fine)]:hover:bg-[var(--sc-surface-2)] [@media(hover:hover)_and_(pointer:fine)]:hover:text-[var(--sc-text)]'
            }`}
          >
            <Icono aria-hidden="true" className="size-4" strokeWidth={2} />
          </button>
        );
      })}
    </div>
  );
}
