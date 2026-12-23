--- TOP 10 CLIENTES CON MAS ALERTAS ---

SELECT id_cliente, SUM(r1_monto_alto + r2_horario_inusual + r3_rafaga + r4_ubicacion_imposible) AS total_alertas
FROM fraude.alertas_fraude 
GROUP BY id_cliente
ORDER BY total_alertas DESC
LIMIT 10; 

--- ALERTAS POR DIA ---

SELECT fecha, 
	SUM(r1_monto_alto) 			AS r1,
	SUM(r2_horario_inusual) 	AS r2,
	SUM(r3_rafaga) 				AS r3,
	SUM(r4_ubicacion_imposible) AS r4
FROM fraude.alertas_fraude 
GROUP BY fecha
ORDER BY fecha DESC; 

--- ALERTA POR CATEGORIA DE COMERCIO ---

SELECT COALESCE(c.categoria, 'Sin comercio') AS categoria,
	SUM(a.r1_monto_alto + a.r2_horario_inusual + a.r3_rafaga + a.r4_ubicacion_imposible) AS total_alertas
FROM fraude.alertas_fraude a
LEFT JOIN fraude.comercios c ON c.id_comercio = a.id_comercio
GROUP BY COALESCE(c.categoria, 'Sin comercio')
ORDER BY total_alertas DESC;