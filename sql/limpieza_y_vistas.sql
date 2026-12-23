--- VISTA CON DATOS LIMPIOS ---

CREATE VIEW fraude.transacciones_limpias AS 
SELECT * FROM fraude.transacciones;

SELECT COUNT(*) FROM fraude.transacciones_limpias;

--- VERIFICAR ID REPETIDOS ---

SELECT id_transaccion, COUNT(*) FROM fraude.transacciones GROUP BY id_transaccion HAVING COUNT(*) > 1;

--- VERIFICAR VALORES EXTRAÑOS EN TIPO DE OPERACION O FRANJA HORARIA ---

SELECT DISTINCT tipo_operacion, COUNT(*) FROM fraude.transacciones GROUP BY tipo_operacion;
SELECT DISTINCT franja_horaria, COUNT(*) FROM fraude.transacciones GROUP BY franja_horaria;

--- VERIFICACION DE VALORES NULLOS EN CIUDAD_OPERACION ---

SELECT COUNT(*) FROM fraude.transacciones WHERE ciudad_operacion IS NULL; 