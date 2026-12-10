/**
 * Contratos del navegador (sin importar clases decoradas).
 * Contrato para la interfaz (agente E):
 *  - Observacion: fila leida (id, periodo 'AAAA-MM', sucursalId, articuloId, texto 1-1000, autor = sub de sesion,
 *    autorNombre opcional para mostrar, creadaEn).
 *  - NuevaObservacion: lo que captura la persona (periodo, sucursalId, articuloId, texto).
 *  - Al crear, la app agrega autor = session.user.id (obligatorio: el servidor lo exige igual al sub),
 *    autorNombre (opcional) y creadaEn = new Date(). Sin editar ni borrar.
 *  - validarNuevaObservacion(n) devuelve lista de errores en espanol (vacia = valida).
 */
export interface Observacion {
  id: string;
  periodo: string;
  sucursalId: number;
  articuloId: number;
  texto: string;
  autor: string;
  autorNombre?: string;
  creadaEn: Date;
}

export type NuevaObservacion = Pick<Observacion, 'periodo' | 'sucursalId' | 'articuloId' | 'texto'>;

export type UniversalAppSchema = {
  Observacion: Observacion;
};

export function validarNuevaObservacion(n: NuevaObservacion): string[] {
  const e: string[] = [];
  if (!/^\d{4}-(0[1-9]|1[0-2])$/.test(n.periodo)) e.push('El periodo debe tener formato AAAA-MM.');
  if (!Number.isInteger(n.sucursalId) || n.sucursalId < 1) e.push('La sucursal debe ser un entero positivo.');
  if (!Number.isInteger(n.articuloId) || n.articuloId < 1) e.push('El articulo debe ser un entero positivo.');
  const len = n.texto.trim().length;
  if (len < 1 || n.texto.length > 1000) e.push('El texto debe tener entre 1 y 1,000 caracteres.');
  return e;
}
