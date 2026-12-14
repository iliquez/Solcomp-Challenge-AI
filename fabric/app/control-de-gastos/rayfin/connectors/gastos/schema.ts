import type { GraphQLBackedConnector } from '@microsoft/rayfin-connector-fabric-graphql';
import type { ConnectorConfig } from '@microsoft/rayfin-connectors';

import { VwCalorSucursalMes } from './VwCalorSucursalMes.js';
import { VwDesviaciones } from './VwDesviaciones.js';
import { VwPrioridades } from './VwPrioridades.js';

export { VwCalorSucursalMes } from './VwCalorSucursalMes.js';
export { VwDesviaciones } from './VwDesviaciones.js';
export { VwPrioridades } from './VwPrioridades.js';

// Solo se exponen las vistas de desviaciones, calor por sucursal y prioridades (modo subconjunto): el resto de tablas de metadata.json no se expone.
export const connectorConfig = {
  connector: 'fabric-sqlanalytics',
  operations: ['read'],
  entities: { VwDesviaciones, VwCalorSucursalMes, VwPrioridades },
} as const satisfies ConnectorConfig;

export type GastosSchema = GraphQLBackedConnector<
  {
    VwDesviaciones: typeof VwDesviaciones;
    VwCalorSucursalMes: typeof VwCalorSucursalMes;
    VwPrioridades: typeof VwPrioridades;
  },
  typeof connectorConfig
>;
