# Reporte de transacciones sospechosas

Análisis de los últimos 30 días (03/11/2026 al 02/12/2026).

<p align="center">
  <img src="banner.jpg" width="100%" alt="Transacciones financieras">
</p>

Autor: Luca Riveron, Analista de datos Junior.

Herramientas utilizadas: Excel (Power Query), PostgreSQL, Power BI.

## Resumen de resultados

| Indicador | Resultado |
| --- | ---: |
| Operaciones analizadas | 6.174 |
| Operaciones con alerta | 242 |
| Total de alertas | 278 |
| Clientes con alerta | 120 |
| Monto sospechoso | 165.132 USD |
| Operaciones con alerta (%) | 3,92 % |
| Monto sospechoso (%) | 25,6 % |

## 1. Objetivos y preguntas de análisis

Problema: Resaltar las transacciones de los últimos 30 días que valen la pena revisar debido a la sospecha de fraude.

Objetivo principal: Elaborar un informe sobre transacciones sospechosas organizadas según el monto, horario y tipo de transacción teniendo en cuenta las cuatro reglas dadas:

| Regla | Condición | Por qué |
| --- | --- | --- |
| R1 Monto alto | Compra POS y online > 1.500 USD; retiro > 800; transferencia > 3.000; pago de servicios > 1.000 | Los umbrales cambian según el tipo porque cada operación tiene montos normales distintos |
| R2 Horario inusual | Operación entre 00:00 y 05:59, sin contar pagos de servicios | La actividad de madrugada es baja. Se excluyen los pagos de servicios porque pueden ser programados |
| R3 Ráfaga | 5 o más operaciones del mismo cliente en 10 minutos | Muchos intentos seguidos pueden indicar prueba de tarjeta |
| R4 Ubicación imposible | Operación en otro país, a menos de 4 horas de una operación anterior en Uruguay | No se puede estar en dos países en tan poco tiempo |

### Objetivos específicos:

- Organizar y limpiar la base de datos de transacciones.

- Definir la regla de detección y determinar el número de operaciones asociadas en ella.

- Determinar quién tiene mayor cantidad de alertas.

- Desarrollar una presentación e informe al comité.

### Preguntas del negocio:

**¿Cuál es el número de transacciones sospechosas y cuánto es su valor?**

**¿Dónde se concentran las operaciones sospechosas?**

**¿Qué clientes deben revisarse primero?**

**¿Hay ciertos días con picos de alerta?**

## 2. Dataset y comprensión de los datos

Fuentes: Base de datos generada con Claude con datos ficticios para crear este proyecto de análisis.

| Archivo | Contenido | Filas |
| --- | --- | --- |
| transacciones.xlsx | Operaciones del período | 6.199 (6.174 después de limpiar) |
| clientes.xlsx | Datos de los clientes (segmento, ciudad, límite diario) | 400 |
| comercios.xlsx | Comercios y su categoría | 60 |
| parametros_reglas.xlsx | Umbrales de las reglas, rangos de monto y franjas | 8 reglas |

Los factores principales de la transacción son: id de la transacción, id del cliente, id del negocio, fecha y hora, monto en USD, tipo de operación, canal, estado, ciudad de la operación y país de la operación.

### Problemas encontrados en los datos:

| Problema | Detalle | Cómo se trató |
| --- | --- | --- |
| Duplicados | 25 filas repetidas por id_transaccion | Se eliminaron (quedaron 6.174) |
| Texto inconsistente | tipo_operacion con mayúsculas y minúsculas mezcladas en unas 30 filas | Se pasó todo a minúscula |
| Ciudades vacías | 35 filas sin ciudad_operacion | Se verificaron los valores nulos en PostgreSQL; tratamiento final no documentado. |
| Espacio de más | “Madrugada “ con un espacio al final | Se recortó con Power Query |

## 3. Metodología

**Etapa 1. Exploración y limpieza en Excel (Power Query).** Se analizaron los valores duplicados, los valores atípicos, las celdas vacías y las mayúsculas.

**Etapa 2. Introducción de las nuevas variables.** La fecha y la hora se dividieron en nuevas variables: Se creó una columna para fecha y otra para hora, luego se creó la franja horaria con una columna condicional tomando en cuenta la hora que devuelve los valores Amanecer,Mañana,Tarde,Noche y rango_monto que fue también con una columna condicional tomando en cuenta la columna monto_usd y esta nueva columna devuelve 0-100,100-500,500-1500,1500-3000,Más de 3000.

**Etapa 3. Resumen en tablas dinámicas.** Se realizó un resumen en una tabla dinámica de las operaciones, cantidad por tipo de transacción, franja horaria y rango por monto para tener un paneo general antes de pasar a aplicar las reglas.

**Etapa 4. Reglas en Excel (R1 y R2) y chequeo.** Se desarrollaron ambas reglas usando fórmulas las cuales en la próxima etapa compararemos con las reglas en PostgreSQL; ambos resultados dan (39 y 149).

**Etapa 5. PostgreSQL.** Importamos todas las tablas y se construyeron todas las reglas. Se eligió PostgreSQL porque R3 y R4 realizan comparaciones de todas las operaciones con las realizadas antes por el mismo cliente, lo cual se puede hacer con funciones de ventana como lag().

**Etapa 6. Power BI.** Se conectó la base de datos, se verificó que estuvieran bien conectadas las tablas, se crearon las medidas a través de DAX y al final se creó el Dashboard.

### Implementación de las reglas en PostgreSQL

Se creó la vista `fraude.alertas_fraude`, que devuelve una columna por cada regla con valor 1 si la operación genera una alerta y 0 en caso contrario. Una misma operación puede tener más de una alerta.

#### R1 – Monto alto

Se verificaron los umbrales según el tipo de operación (39 alertas).

```sql
SELECT COUNT(*) 
FROM fraude.transacciones_limpias 
WHERE (tipo_operacion = 'compra pos' AND monto_usd > 1500)
	OR (tipo_operacion = 'compra online' AND monto_usd > 1500)
	OR (tipo_operacion = 'retiro cajero' AND monto_usd > 800)
	OR (tipo_operacion = 'transferencia' AND monto_usd > 3000)
	OR (tipo_operacion = 'pago de servicios' AND monto_usd > 1000);
```

#### R2 – Horario inusual

Se excluyeron los pagos de servicios (149 alertas).

```sql
SELECT COUNT(*) FROM fraude.transacciones_limpias WHERE hora < TIME '06:00' AND tipo_operacion <> 'pago de servicios';
```

#### R3 – Ráfaga

Se utilizaron funciones de ventana para contar las operaciones anteriores y siguientes en intervalos de 10 minutos.

```sql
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
```

#### R4 – Ubicación imposible

Se utilizó `LAG()` para comparar con la operación inmediatamente anterior del mismo cliente. El código incluye exactamente 4 horas (`<=`).

```sql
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
```

## 4. Hallazgos

### Hallazgo 1. Pocas operaciones concentran una cuarta parte del dinero.

Hay 242 operaciones con alerta de las cuales representan el 3,92% de las transacciones totales pero involucran el movimiento de 165.132 USD lo que representa un 25,6% del monto total de los datos.

### Hallazgo 2. La madrugada concentra un gran número de alertas.

En la madrugada hay 149 operaciones con alerta de las 242 totales.

Hay que tener en cuenta que R2 registra cada actividad nocturna, por eso esta cifra está parcialmente determinada por la regla establecida y por sí sola no debe ser considerada fraude.

Las transacciones al amanecer son 160 en número con un valor promedio de transacción de 260 USD, mientras que el valor promedio de todas las transacciones es de 105 USD. Aunque existe una diferencia en el valor, con estos datos no se puede decir que el factor del tiempo sea la causa.

### Hallazgo 3. La mayoría de las alertas son montos chicos.

174 de las 242 operaciones con alerta (72%) son de menos de 500 USD (94 operaciones en el rango 100-500 y 80 en 0-100).

### Hallazgo 4. Los montos altos son pocos, pero representan una gran parte del total del movimiento.

17 transacciones que superan los $3000 suman redondeando unos 82.000 USD lo que representa aproximadamente el 13% del valor total mientras que representan un 0.3% de las transacciones.

### Hallazgo 5. Un grupo chico de clientes explica gran parte de las alertas.

| Cliente | Alertas |
| --- | --- |
| C0385 | 20 |
| C0071 | 18 |
| C0137 | 14 |
| C0199 | 12 |
| C0080 | 11 |

Esos cinco clientes generan 75 de las 278 alertas (27%).

### Hallazgo 6. Las compras concentran las alertas.

Las compras en línea (101) y las compras en punto de venta (80) representan 181 de 242 transacciones alertadas (75%). La transferencia (34) y el retiro en cajero automático (27) siguen siendo relevantes.

### Hallazgo 7. Ubicación imposible.

La regla marcó 5 operaciones hechas fuera de Uruguay (Brasil, España y EE.UU.), todas a menos de 4 horas de una operación del mismo cliente en Uruguay.

## 5. Visualización de datos

![Dashboard de transacciones sospechosas en Power BI](dashboard.png)

| Visual | Qué muestra | Conclusión |
| --- | --- | --- |
| Tarjetas de KPI | Total de operaciones, alertas, operaciones con alerta, monto sospechoso, clientes con alerta y porcentaje | 3,92 % de las operaciones y 25,6 % del monto |
| Barras por tipo de operación | Operaciones con alerta por tipo | Las compras suman el 75 % |
| Barras por franja horaria | Operaciones con alerta por franja | La madrugada tiene 149, pero por diseño de R2 |
| Barras por rango de monto | Operaciones con alerta por rango en USD | La mayoría son de menos de 500 USD |
| Línea diaria | Operaciones con alerta por fecha | Hay días con picos puntuales 04/11 y 20/11 |
| Tabla Top de clientes | Clientes con más alertas y monto sospechoso | Cinco clientes concentran el 27 % de las alertas |
| Segmentadores | Filtros por fecha y tipo de operación | Permiten ver cada corte por separado |

## 6. Conclusiones

**¿Cuál es el número de transacciones sospechosas y cuánto es su valor?**

Hay un total de 242 operaciones sospechosas y 278 alertas (una operación puede tener más de una alerta) y acumula un monto de 165.132 USD.

**¿Dónde se concentran las operaciones sospechosas?**

Las principales operaciones sospechosas se dan en las compras (online o en comercios), en la madrugada y con montos menores a 500 USD.

**¿Qué clientes deben revisarse primero?**

Los clientes por revisar primero son C0385, C0071, C0137, C0199 y C0080.

**¿Hay ciertos días con picos de alerta?**

Observando el gráfico de líneas del dashboard podemos ver dos picos importantes que se dieron el 04/11 con 24 operaciones con alerta y el 20/11 con 26 operaciones con alerta.

## 7. Recomendaciones

**Recomendación 1. Revisar primero a los clientes con más alertas.** Verificar los cinco clientes con más alertas e intentar visualizar patrones.

**Recomendación 2. Ajuste en R2 – regla de horario.** Usar la madrugada como refuerzo junto con otra regla, no como alerta individual.

**Recomendación 3. Controlar ráfagas.** Verificar o bloquear temporalmente la cuenta tras varios intentos seguidos.

**Recomendación 4. Verificar montos superiores a 3.000 USD.** 17 operaciones, cerca de 13% del monto total

## 8. Archivos SQL del proyecto

| Archivo | Contenido |
| --- | --- |
| [creacion_tablas.sql](creacion_tablas.sql) | Creación del esquema `fraude`, las cuatro tablas y sus claves foráneas. |
| [limpieza_y_vistas.sql](limpieza_y_vistas.sql) | Vista de transacciones y verificaciones de duplicados, valores extraños y nulos. |
| [reglas_alertas.sql](reglas_alertas.sql) | Desarrollo de las cuatro reglas, vista de alertas y consultas de verificación. |
| [consultas_resmen.sql](consultas_resmen.sql) | Top 10 de clientes con más alertas, alertas por día y por categoría de comercio. |

### Orden de ejecución

1. Ejecutar `creacion_tablas.sql`.
2. Importar los datos previamente limpiados en Power Query (clientes y comercios antes de transacciones).
3. Ejecutar `limpieza_y_vistas.sql`.
4. Ejecutar `reglas_alertas.sql`.
5. Ejecutar `consultas_resmen.sql` y conectar los datos a Power BI.

## Alcance del análisis

Los datos son ficticios. Las reglas permiten identificar operaciones que valen la pena revisar, pero una alerta no confirma un fraude. Los resultados presentados corresponden al informe y al dashboard; no se volvieron a calcular sin los archivos de datos originales.

