import { date, entity, int, role, text, uuid } from '@microsoft/rayfin-core';

/**
 * Nota sobre una desviacion (periodo + sucursalId + articuloId). Solo se crea y se lee:
 * no se concede update ni delete. Cualquier usuario autenticado lee todas.
 * `autor` debe ser igual al claim `sub` de la sesion: la politica de create rechaza otro valor,
 * asi que el cliente no puede falsificarlo. `creadaEn` lo pone la app y la plataforma no
 * permite imponerlo (limite conocido).
 */
@entity()
@role('authenticated', 'read')
@role('authenticated', 'create', {
  policy: (claims, item) => claims.sub.eq(item.autor),
})
export class Observacion {
  @uuid() id!: string;
  @text({ min: 7, max: 7, regex: /^\d{4}-(0[1-9]|1[0-2])$/ }) periodo!: string;
  @int({ min: 1 }) sucursalId!: number;
  @int({ min: 1 }) articuloId!: number;
  @text({ min: 1, max: 1000 }) texto!: string;
  @text({ max: 200 }) autor!: string;
  @text({ optional: true, max: 200 }) autorNombre?: string;
  @date() creadaEn!: Date;
}
