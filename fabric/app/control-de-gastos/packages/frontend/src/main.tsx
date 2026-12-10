//-----------------------------------------------------------------------
// <copyright company="Microsoft Corporation">
//        Copyright (c) Microsoft Corporation.  All rights reserved.
//        Licensed under the MIT license. See LICENSE file in the project root for full license information.
// </copyright>
//-----------------------------------------------------------------------

import { createRoot } from 'react-dom/client';

import { Root } from './Root';
import { bootstrapAuth } from './services/rayfin-auth.service';

import './global.css';

// Solo desarrollo: ?demo=1 omite la autenticacion (en produccion DEV es false y esta rama se elimina).
const rayfinAuthService =
  import.meta.env.DEV && new URLSearchParams(location.search).get('demo') === '1'
    ? (await import('./demo-auth')).demoAuthService
    : await bootstrapAuth();

createRoot(document.getElementById('root')!).render(
  <Root rayfinAuthService={rayfinAuthService} />
);

