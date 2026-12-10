import type { OpaqueSession } from '@microsoft/rayfin-auth';

import type { IAuthService } from './services/rayfin-auth.service';

/** SOLO desarrollo (?demo=1): sesion simulada para revisar el diseno sin Fabric. Solo se importa bajo import.meta.env.DEV. */
const sesion = {
  isAuthenticated: true,
  isAnonymous: false,
  user: { id: 'demo', email: 'demo@solcomp.local' },
} as unknown as OpaqueSession;

export const demoAuthService: IAuthService = {
  config: { kind: 'ready' },
  canSignIn: false,
  resolveSession: async () => sesion,
  signIn: async () => sesion,
};
