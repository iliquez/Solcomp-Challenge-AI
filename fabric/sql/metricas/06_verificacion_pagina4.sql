-- Pagina 4 del tablero (orden sin Inicio): "Observaciones". Calculo independiente en T-SQL sobre dbo.observaciones, el
-- acceso directo del Lakehouse a la base de datos de la Fabric App. Cada resultado equivale a una consulta de
-- powerbi/verificacion/pagina4.dax, en el mismo orden, con las llaves primero. Las fechas se comparan al minuto, como las
-- muestra el tablero (el modelo redondea los segundos y SQL los trunca).

-- 1. Indicadores de la tarjeta
SELECT COUNT(*) AS total, COUNT(DISTINCT articuloId) AS partidas, CONVERT(VARCHAR(16), MAX(creadaEn), 120) AS ultima
FROM dbo.observaciones;

-- 2. Tabla de observaciones: fecha, periodo, sucursal, articulo, texto y autor (nombres de las dimensiones por su id)
SELECT CONVERT(VARCHAR(16), o.creadaEn, 120) AS creada, o.periodo, s.Nombre AS sucursal, a.Descripcion AS articulo, o.texto,
       o.autorNombre AS autor, COUNT(*) AS n
FROM dbo.observaciones AS o
LEFT JOIN gold.dim_sucursal AS s ON s.SucursalId = o.sucursalId
LEFT JOIN gold.dim_articulo AS a ON a.ArticuloId = o.articuloId
GROUP BY CONVERT(VARCHAR(16), o.creadaEn, 120), o.periodo, s.Nombre, a.Descripcion, o.texto, o.autorNombre;
