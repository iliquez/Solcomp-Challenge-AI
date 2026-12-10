import { createContext, useContext } from 'react';

import type { ThemePreference } from './use-theme';

interface ThemeContextValue {
  isDark: boolean;
  preference: ThemePreference;
  setPreference: (next: ThemePreference) => void;
  toggleTheme: () => void;
}

export const ThemeContext = createContext<ThemeContextValue>({
  isDark: false,
  preference: 'system',
  setPreference: () => {},
  toggleTheme: () => {},
});

/** Lee el tema actual. `useThemeContext` queda como alias. */
export function useTheme() {
  return useContext(ThemeContext);
}

export const useThemeContext = useTheme;
