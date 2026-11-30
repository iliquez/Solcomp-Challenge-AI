-- Tarea 2.7 - Genera dim_fecha: un dia por fila, 2024-01-01 a 2026-12-31 (Spark SQL, idempotente).
-- Solo inserta las fechas que aun no existen, de modo que una segunda ejecucion no cambia nada.
-- {{usuario}} lo reemplaza ejecutar_scripts.py con el parametro USUARIO (por defecto trusted-service-user).
-- Los nombres de dias y meses son valores de dominio en PascalCase.
INSERT INTO gold.dim_fecha (Fecha, Anio, Mes, DiaSemana, NombreDiaSemana, SemanaAnio, NombreMes,
                            NombreMesCorto, Trimestre, AnioMes, UsuarioCreacion, FechaCreacion)
SELECT c.d,
       year(c.d),
       month(c.d),
       weekday(c.d) + 1,
       element_at(array('Lunes', 'Martes', 'Miercoles', 'Jueves', 'Viernes', 'Sabado', 'Domingo'), weekday(c.d) + 1),
       weekofyear(c.d),
       element_at(array('Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre',
                        'Octubre', 'Noviembre', 'Diciembre'), month(c.d)),
       element_at(array('Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'), month(c.d)),
       quarter(c.d),
       date_format(c.d, 'yyyy-MM'),
       '{{usuario}}',
       current_timestamp()
FROM (SELECT explode(sequence(DATE'2024-01-01', DATE'2026-12-31', INTERVAL 1 DAY)) AS d) c
WHERE NOT EXISTS (SELECT 1 FROM gold.dim_fecha f WHERE f.Fecha = c.d)
