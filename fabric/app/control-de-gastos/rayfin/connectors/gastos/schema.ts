import type { GraphQLBackedConnector } from '@microsoft/rayfin-connector-fabric-graphql';
import type { ConnectorConfig } from '@microsoft/rayfin-connectors';

import { VwDesviaciones } from './VwDesviaciones.js';

export { VwDesviaciones } from './VwDesviaciones.js';

// Solo se genero la vista de desviaciones (modo subconjunto): el resto de tablas de metadata.json no se expone.
export const connectorConfig = {
  connector: 'fabric-sqlanalytics',
  operations: ['read'],
  entities: { VwDesviaciones },
} as const satisfies ConnectorConfig;

export type GastosSchema = GraphQLBackedConnector<
  { VwDesviaciones: typeof VwDesviaciones },
  typeof connectorConfig
>;
