import { boolean, decimal, entity, int, role, text } from '@microsoft/rayfin-core';
import { Source } from '@microsoft/rayfin-connectors';

// Vista gold.vw_desviaciones (contrato en fabric/sql/vistas/01_vw_desviaciones.sql). Solo lectura.
// La llave logica (periodo, sucursal, articulo) la define el grano de la vista; una vista no trae PK en el catalogo.
// DesviacionAbs = ABS(Desviacion): DAB solo ordena por columnas, no por expresiones.
@role('authenticated', ['read'])
@entity()
export class VwDesviaciones extends Source({
  schema: 'gold',
  table: 'vw_desviaciones',
  primaryKey: ['periodo', 'sucursalId', 'articuloId'],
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
  @decimal({ column: 'DesviacionAbs', precision: 18, scale: 2 }) desviacionAbs!: number;
  @decimal({ column: 'DesviacionPct', optional: true, precision: 18, scale: 4 }) desviacionPct?: number;
  @boolean({ column: 'MesParcial' }) mesParcial!: boolean;
}
