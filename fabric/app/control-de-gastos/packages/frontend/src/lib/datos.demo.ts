// Cliente simulado SOLO para `npm run dev:frontend` con ?demo=1 (ver DEMO en datos.ts). Nunca llega al build.
import { crearClienteFalso, generarModeloDemo } from './datos.fixtures';

let cliente: unknown;
export function clienteDemo(): unknown {
  const ahora = Date.now();
  const obs = [
    { id: 'o1', periodo: '2026-10', sucursalId: 1, articuloId: 10, texto: 'Compra extraordinaria por cierre de trimestre.', autor: 'sub-2', autorNombre: 'ana@solcomp.test', creadaEn: new Date(ahora - 3 * 86400000) },
    { id: 'o2', periodo: '2026-10', sucursalId: 1, articuloId: 10, texto: 'Se pidió cotización a otro proveedor.', autor: 'sub-1', autorNombre: 'luis@solcomp.test', creadaEn: new Date(ahora - 2 * 3600000) },
  ];
  const m = generarModeloDemo();
  return (cliente ??= crearClienteFalso({ id: 'sub-1', email: 'demo@solcomp.test' }, m.desviaciones, obs, { VwCalorSucursalMes: m.calor, VwPrioridades: m.prioridades }).cliente);
}
