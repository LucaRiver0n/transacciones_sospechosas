--- ALERTA R1 CANTIDAD --- resultado esperado 39

SELECT COUNT(*) 
FROM fraude.transacciones_limpias 
WHERE (tipo_operacion = 'compra pos' AND monto_usd > 1500)
	OR (tipo_operacion = 'compra online' AND monto_usd > 1500)
	OR (tipo_operacion = 'retiro cajero' AND monto_usd > 800)
	OR (tipo_operacion = 'transferencia' AND monto_usd > 3000)
	OR (tipo_operacion = 'pago de servicios' AND monto_usd > 1000);

--- ALERTA R1 DETALLADO --- 

SELECT tipo_operacion, COUNT(*) 
FROM fraude.transacciones_limpias
WHERE (tipo_operacion = 'compra pos' AND monto_usd > 1500)
	OR (tipo_operacion = 'compra online' AND monto_usd > 1500)
	OR (tipo_operacion = 'retiro cajero' AND monto_usd > 800)
	OR (tipo_operacion = 'transferencia' AND monto_usd > 3000)
	OR (tipo_operacion = 'pago de servicios' AND monto_usd > 1000)
GROUP BY tipo_operacion;

--- ALERTA R2 CANTIDAD --- resultado esperado 149

SELECT COUNT(*) FROM fraude.transacciones_limpias WHERE hora < TIME '06:00' AND tipo_operacion <> 'pago de servicios';

--- ALERTA R3 --- resultado esperado 10 clientes
WITH conteo_rafaga AS (
	SELECT id_cliente, fecha_hora, COUNT(*) OVER (PARTITION BY id_cliente ORDER BY fecha_hora RANGE BETWEEN INTERVAL '10 minutes'  PRECEDING AND CURRENT ROW) AS ops_previas_10min,
	 COUNT(*) OVER (PARTITION BY id_cliente ORDER BY fecha_hora RANGE BETWEEN CURRENT ROW AND INTERVAL '10 minutes' FOLLOWING) AS ops_siguientes_10min
	FROM fraude.transacciones_limpias
)
SELECT id_cliente, COUNT(*) AS transacciones_rafaga
FROM conteo_rafaga
WHERE ops_previas_10min >= 5
	OR ops_siguientes_10min >= 5
GROUP BY id_cliente
ORDER BY transacciones_rafaga DESC;
	
--- ALERTA R4 --- resultado esperado 5 filas 

WITH base AS (
SELECT id_cliente, fecha_hora, pais_operacion,
		LAG(pais_operacion) OVER(PARTITION BY id_cliente ORDER BY fecha_hora) AS pais_anterior,
		LAG(fecha_hora) OVER(PARTITION BY id_cliente ORDER BY fecha_hora) AS hora_anterior 
FROM fraude.transacciones_limpias
)
SELECT * 
FROM base 
WHERE pais_operacion <> 'Uruguay'
	AND pais_anterior = 'Uruguay'
	AND fecha_hora - hora_anterior <= INTERVAL '4 hours' ;

--- VISTA DE ALERTAS ---

CREATE VIEW fraude.alertas_fraude AS
WITH conteo_rafaga AS (
	SELECT id_transaccion, COUNT(*) OVER (PARTITION BY id_cliente ORDER BY fecha_hora RANGE BETWEEN INTERVAL '10 minutes' PRECEDING AND CURRENT ROW) AS ops_previas_10min,
		COUNT(*) OVER (PARTITION BY id_cliente ORDER BY fecha_hora RANGE BETWEEN CURRENT ROW AND INTERVAL '10 minutes' FOLLOWING) AS ops_siguientes_10min
	FROM fraude.transacciones_limpias),
con_operacion_previa AS (
	SELECT id_transaccion,
		LAG(pais_operacion) OVER (PARTITION BY id_cliente ORDER BY fecha_hora) AS pais_anterior,
		LAG(fecha_hora)     OVER (PARTITION BY id_cliente ORDER BY fecha_hora) AS hora_anterior
	FROM fraude.transacciones_limpias
)
SELECT
    t.id_transaccion,
    t.id_cliente,
    t.id_comercio,
    t.fecha,
    t.fecha_hora,
    t.tipo_operacion,
    t.monto_usd,
	t.franja_horaria,
	t.rango_monto,
	t.canal,
	t.pais_operacion,
	t.ciudad_operacion,
	t.estado,

	CASE WHEN (t.tipo_operacion = 'compra pos'        AND t.monto_usd > 1500)
           OR (t.tipo_operacion = 'compra online'     AND t.monto_usd > 1500)
           OR (t.tipo_operacion = 'retiro cajero'     AND t.monto_usd > 800)
           OR (t.tipo_operacion = 'transferencia'     AND t.monto_usd > 3000)
           OR (t.tipo_operacion = 'pago de servicios' AND t.monto_usd > 1000)
         THEN 1 ELSE 0 END AS r1_monto_alto,

	CASE WHEN t.hora < TIME '06:00' AND t.tipo_operacion <> 'pago de servicios'
         THEN 1 ELSE 0 END AS r2_horario_inusual,

	CASE WHEN r.ops_previas_10min >= 5 OR r.ops_siguientes_10min >= 5
         THEN 1 ELSE 0 END AS r3_rafaga,

	CASE WHEN t.pais_operacion <> 'Uruguay'
          AND p.pais_anterior = 'Uruguay'
          AND t.fecha_hora - p.hora_anterior <= INTERVAL '4 hours'
         THEN 1 ELSE 0 END AS r4_ubicacion_imposible

FROM fraude.transacciones_limpias t
LEFT JOIN conteo_rafaga r         ON r.id_transaccion = t.id_transaccion
LEFT JOIN con_operacion_previa p  ON p.id_transaccion = t.id_transaccion;

--- VERIFICACION ---

SELECT SUM(r1_monto_alto)          AS r1,   -- 39
       SUM(r2_horario_inusual)     AS r2,   -- 149
       SUM(r3_rafaga)              AS r3,   -- 85
       SUM(r4_ubicacion_imposible) AS r4    -- 5 o menos
FROM fraude.alertas_fraude;