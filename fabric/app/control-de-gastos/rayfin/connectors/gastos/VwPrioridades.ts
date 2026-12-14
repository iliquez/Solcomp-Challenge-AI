import { decimal, entity, int, role, text } from '@microsoft/rayfin-core';
import { Source } from '@microsoft/rayfin-connectors';

// Vista gold.vw_prioridades (contrato y formula del Puntaje en fabric/sql/vistas/03_vw_prioridades.sql). Solo lectura.
// Llave logica (sucursal, articulo): la vista solo trae el ultimo mes completo.
@role('authenticated', ['read'])
@entity()
export class VwPrioridades extends Source({
  schema: 'gold',
  table: 'vw_prioridades',
  primaryKey: ['sucursalId', 'articuloId'],
}) {
  @text({ column: 'Periodo', max: 7 }) periodo!: string;
  @int({ column: 'SucursalId' }) sucursalId!: number;
  @text({ column: 'SucursalNombre' }) sucursalNombre!: string;
  @text({ column: 'Region' }) region!: string;
  @int({ column: 'ArticuloId' }) articuloId!: number;
  @text({ column: 'ArticuloCodigo' }) articuloCodigo!: string;
  @text({ column: 'ArticuloDescripcion' }) articuloDescripcion!: string;
  @text({ column: 'FamiliaNombre', optional: true }) familiaNombre?: string;
  @decimal({ column: 'GastoVigente', precision: 18, scale: 2 }) gastoVigente!: number;
  @decimal({ column: 'Presupuesto', precision: 18, scale: 2 }) presupuesto!: number;
  @decimal({ column: 'Desviacion', precision: 18, scale: 2 }) desviacion!: number;
  @decimal({ column: 'DesviacionPct', optional: true, precision: 18, scale: 4 }) desviacionPct?: number;
  @int({ column: 'MesesConsecutivosSobre' }) mesesConsecutivosSobre!: number;
  @decimal({ column: 'DesviacionAcum12m', precision: 18, scale: 2 }) desviacionAcum12m!: number;
  @text({ column: 'ProveedorTopNombre', optional: true }) proveedorTopNombre?: string;
  @decimal({ column: 'ProveedorTopParticipacion', optional: true, precision: 9, scale: 4 }) proveedorTopParticipacion?: number;
  @decimal({ column: 'Puntaje', precision: 5, scale: 1 }) puntaje!: number;
}
