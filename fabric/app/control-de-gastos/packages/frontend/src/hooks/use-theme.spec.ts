import { act, cleanup, renderHook } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { useAppTheme } from './use-theme';

let systemTheme: MediaQueryList;
let setSystemTheme: (isDark: boolean) => void;
const root = document.documentElement;

beforeEach(() => {
  const events = new window.EventTarget();
  systemTheme = {
    matches: false,
    media: '(prefers-color-scheme: dark)',
    onchange: null,
    addListener: vi.fn(),
    removeListener: vi.fn(),
    addEventListener: vi.fn(events.addEventListener.bind(events)),
    removeEventListener: vi.fn(events.removeEventListener.bind(events)),
    dispatchEvent: events.dispatchEvent.bind(events),
  };
  vi.stubGlobal('matchMedia', vi.fn(() => systemTheme));
  setSystemTheme = (isDark) => {
    Object.assign(systemTheme, { matches: isDark });
    systemTheme.dispatchEvent(new Event('change'));
  };
});

afterEach(() => {
  cleanup();
  localStorage.clear();
  root.removeAttribute('data-theme');
  root.classList.remove('dark');
  vi.unstubAllGlobals();
});

describe('app theme', () => {
  it.each([false, true])('sigue al sistema por defecto (dark=%s)', (isDark) => {
    setSystemTheme(isDark);
    const { result } = renderHook(useAppTheme);
    expect(result.current.preference).toBe('system');
    expect(result.current.isDark).toBe(isDark);
    expect(root).toHaveAttribute('data-theme', isDark ? 'dark' : 'light');
    expect(root.classList.contains('dark')).toBe(isDark);
  });

  it('sigue los cambios del sistema en vivo', () => {
    const { result } = renderHook(useAppTheme);
    act(() => setSystemTheme(true));
    expect(result.current.isDark).toBe(true);
    act(() => setSystemTheme(false));
    expect(result.current.isDark).toBe(false);
  });

  it('guarda la eleccion manual y la respeta frente al sistema', () => {
    const { result } = renderHook(useAppTheme);
    act(() => result.current.setPreference('dark'));
    act(() => setSystemTheme(false));
    expect(result.current.isDark).toBe(true);
    expect(localStorage.getItem('sc-theme')).toBe('dark');
    expect(root).toHaveAttribute('data-theme', 'dark');
  });

  it('lee la preferencia guardada y "sistema" la borra', () => {
    localStorage.setItem('sc-theme', 'dark');
    const { result } = renderHook(useAppTheme);
    expect(result.current.isDark).toBe(true);
    act(() => result.current.setPreference('system'));
    expect(localStorage.getItem('sc-theme')).toBeNull();
    expect(result.current.isDark).toBe(false);
  });

  it('toggleTheme alterna claro y oscuro', () => {
    const { result } = renderHook(useAppTheme);
    act(() => result.current.toggleTheme());
    expect(result.current.preference).toBe('dark');
    act(() => result.current.toggleTheme());
    expect(result.current.preference).toBe('light');
  });

  it('quita el listener del sistema al desmontar', () => {
    const { unmount } = renderHook(useAppTheme);
    const listener = vi.mocked(systemTheme.addEventListener).mock.calls[0][1];
    unmount();
    expect(systemTheme.removeEventListener).toHaveBeenCalledWith('change', listener);
  });
});
