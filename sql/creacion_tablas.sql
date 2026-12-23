CREATE SCHEMA fraude;

SELECT schema_name
FROM information_schema.schemata;


--- CREACION TABLA CLIENTES ---

CREATE TABLE fraude.clientes (
    id_cliente VARCHAR(20) PRIMARY KEY,
    nombre VARCHAR(100),
    edad INTEGER,
    ciudad VARCHAR(100),
    segmento VARCHAR(50),
    fecha_alta DATE,
    limite_diario_usd INTEGER
);

--- CREACION TABLA COMERCIOS ---

CREATE TABLE fraude.comercios (
    id_comercio VARCHAR(20) PRIMARY KEY,
    nombre_comercio VARCHAR(150),
    categoria VARCHAR(100),
    ciudad VARCHAR(150),
	pais VARCHAR (150)
);


--- CREACION TABLA TRANSACCIONES ---

CREATE TABLE fraude.transacciones (
    id_transaccion VARCHAR(20) PRIMARY KEY,
    id_cliente VARCHAR(20),
    id_comercio VARCHAR(20),
	fecha_hora TIMESTAMP,
	fecha DATE,
	hora TIME,
	franja_horaria VARCHAR(30),
	monto_usd NUMERIC(30,2),
	rango_monto VARCHAR(20),
	tipo_operacion VARCHAR(20),
	canal VARCHAR(20),
	estado VARCHAR(20),
	ciudad_operacion VARCHAR(20),
	pais_operacion VARCHAR(20),
	alerta_r1 INTEGER,
	alerta_r2 INTEGER
);

--- CREACION TABLA PARAMETROS ---

CREATE TABLE fraude.parametros_reglas (
	regla VARCHAR(100),
	umbral VARCHAR(200),
	descripcion VARCHAR(200)
);

--- CLAVES FORANEAS ---

ALTER TABLE fraude.transacciones
  ADD CONSTRAINT fk_tx_cliente FOREIGN KEY (id_cliente) REFERENCES fraude.clientes(id_cliente);

ALTER TABLE fraude.transacciones
  ADD CONSTRAINT fk_tx_comercio FOREIGN KEY (id_comercio) REFERENCES fraude.comercios(id_comercio);
  
--- COMPROBACION DE CREACION DE TABLAS ---

SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'fraude'
ORDER BY table_name;
