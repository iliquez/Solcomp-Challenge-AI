import { useCallback, useEffect, useState } from 'react';

export type ThemePreference = 'light' | 'dark' | 'system';

export const THEME_STORAGE_KEY = 'sc-theme';
const THEME_COLOR = { light: '#f4f8fb', dark: '#0a2240' } as const;

function readPreference(): ThemePreference {
  try {
    const v = localStorage.getItem(THEME_STORAGE_KEY);
    if (v === 'light' || v === 'dark') return v;
  } catch {
    /* almacenamiento no disponible: se usa el sistema */
  }
  return 'system';
}

const systemDark = () => window.matchMedia('(prefers-color-scheme: dark)').matches;

/** Unico mecanismo de tema: data-theme + .dark + color-scheme + theme-color en <html>. */
function applyTheme(isDark: boolean) {
  const root = document.documentElement;
  root.setAttribute('data-theme', isDark ? 'dark' : 'light');
  root.classList.toggle('dark', isDark);
  root.style.colorScheme = isDark ? 'dark' : 'light';
  document
    .querySelector('meta[name="theme-color"]')
    ?.setAttribute('content', THEME_COLOR[isDark ? 'dark' : 'light']);
}

/** Preferencia claro/oscuro/sistema (guardada en localStorage) que sigue al sistema en vivo. */
export function useAppTheme() {
  const [preference, setPreferenceState] = useState<ThemePreference>(readPreference);
  const [isSystemDark, setIsSystemDark] = useState(systemDark);
  const isDark = preference === 'system' ? isSystemDark : preference === 'dark';

  useEffect(() => {
    const mq = window.matchMedia('(prefers-color-scheme: dark)');
    const update = () => setIsSystemDark(mq.matches);
    mq.addEventListener('change', update);
    return () => mq.removeEventListener('change', update);
  }, []);

  useEffect(() => applyTheme(isDark), [isDark]);

  const setPreference = useCallback((next: ThemePreference) => {
    try {
      if (next === 'system') localStorage.removeItem(THEME_STORAGE_KEY);
      else localStorage.setItem(THEME_STORAGE_KEY, next);
    } catch {
      /* la preferencia vale solo para esta sesion */
    }
    setPreferenceState(next);
  }, []);

  const toggleTheme = useCallback(
    () => setPreference(isDark ? 'light' : 'dark'),
    [isDark, setPreference]
  );

  return { isDark, preference, setPreference, toggleTheme };
}
