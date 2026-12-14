import { boolean, decimal, entity, int, role, text } from '@microsoft/rayfin-core';
import { Source } from '@microsoft/rayfin-connectors';

// Vista gold.vw_calor_sucursal_mes (contrato en fabric/sql/vistas/02_vw_calor_sucursal_mes.sql). Solo lectura.
// Llave logica (periodo, sucursal): una vista no trae PK en el catalogo.
@role('authenticated', ['read'])
@entity()
export class VwCalorSucursalMes extends Source({
  schema: 'gold',
  table: 'vw_calor_sucursal_mes',
  primaryKey: ['periodo', 'sucursalId'],
}) {
  @text({ column: 'Periodo', max: 7 }) periodo!: string;
  @int({ column: 'SucursalId' }) sucursalId!: number;
  @text({ column: 'SucursalNombre' }) sucursalNombre!: string;
  @text({ column: 'Region' }) region!: string;
  @decimal({ column: 'GastoVigente', precision: 18, scale: 2 }) gastoVigente!: number;
  @decimal({ column: 'Presupuesto', precision: 18, scale: 2 }) presupuesto!: number;
  @decimal({ column: 'Desviacion', precision: 18, scale: 2 }) desviacion!: number;
  @decimal({ column: 'DesviacionPct', optional: true, precision: 18, scale: 4 }) desviacionPct?: number;
  @boolean({ column: 'MesParcial' }) mesParcial!: boolean;
}
