-- ============================================================================
-- DUOC UC | Consulta de Bases de Datos | PRY2205
-- Semana 9 - Evaluacion Final Transversal - Forma B
-- Caso de negocio: PANGOPLIN
-- Estudiante: Pablo Marquez Barria
-- Plataforma: Oracle Cloud / SQL Developer
-- ============================================================================
-- INSTRUCCIONES:
-- Archivo unico de soluciones, organizado en bloques por usuario y en el
-- orden de dependencias. Cambiar de conexion antes de cada bloque.
-- No ejecutar todo desde una sola conexion.
-- En la base ya implementada ejecutar SOLO consultas de comprobacion.
-- Los bloques de creacion son para una instalacion nueva; no eliminan datos.
-- Preparacion del modelo: usar el script oficial de creacion y poblado
-- PRY2205_EFT_S9_CreaEsquemaPoblado (forma B).sql, entregado por Duoc UC.
-- Ejecutarlo como PRY2205_EFT solamente en un esquema nuevo, porque contiene
-- DROP TABLE. Si se usa Database Actions, cargar DDL y poblado por bloques.
-- No se adjunta el poblado de la institucion ni contrasenas reales.
-- Las consultas SHOW USER son comandos de SQL Developer (ejecucion F5).
-- En Database Actions puede usarse SELECT USER FROM DUAL.
-- ============================================================================

-- ============================================================================
-- BLOQUE 1 - ADMIN | CASO 1: SEGURIDAD
-- ============================================================================
SHOW USER;
SELECT USER AS usuario_actual FROM dual;

-- Solo en caso de instalacion nueva. Sustituir cada contrasena de ejemplo
-- por una distinta y segura (12 o mas caracteres, 2 mayusculas, 1 minuscula,
-- 2 numeros; no incluir el nombre de cuenta). No publicar las contrasenas.
-- Las instrucciones CREATE USER quedan comentadas por seguridad.
-- CREATE USER PRY2205_EFT IDENTIFIED BY "<CONTRASENA_OWNER>"
--     DEFAULT TABLESPACE DATA TEMPORARY TABLESPACE TEMP QUOTA 10M ON DATA;
-- CREATE USER PRY2205_EFT_DES IDENTIFIED BY "<CONTRASENA_DES>"
--     DEFAULT TABLESPACE DATA TEMPORARY TABLESPACE TEMP QUOTA 10M ON DATA;
-- CREATE USER PRY2205_EFT_CON IDENTIFIED BY "<CONTRASENA_CON>"
--     DEFAULT TABLESPACE DATA TEMPORARY TABLESPACE TEMP QUOTA 10M ON DATA;

GRANT CREATE SESSION TO PRY2205_EFT;
GRANT CREATE SESSION TO PRY2205_EFT_DES;
GRANT CREATE SESSION TO PRY2205_EFT_CON;

-- Privilegios de sistema individuales, segun la tarea de cada usuario.
-- El propietario puede crear indices sobre sus propias tablas sin CREATE ANY INDEX.
GRANT CREATE TABLE, CREATE VIEW, CREATE SEQUENCE,
      CREATE SYNONYM, CREATE PUBLIC SYNONYM TO PRY2205_EFT;
GRANT CREATE TABLE, CREATE SEQUENCE, CREATE TRIGGER TO PRY2205_EFT_DES;

-- Crear solamente si no existen; si el nombre se uso en la semana 8,
-- revisar sus privilegios y destinatarios antes de reutilizarlo.
-- En nuestra implementacion, el rol anterior de semana 8 se separo para
-- preservar los permisos de PRY2205_USER1 y evitar privilegios excedentes.
-- No ejecutar la migracion siguiente en una base nueva ni repetirla:
-- CREATE ROLE PRY2205_ROL_D_S8;
-- GRANT CREATE TABLE, CREATE VIEW, CREATE SYNONYM, CREATE PUBLIC SYNONYM
--     TO PRY2205_ROL_D_S8;
-- GRANT PRY2205_ROL_D_S8 TO PRY2205_USER1;
-- REVOKE PRY2205_ROL_D FROM PRY2205_USER1;
-- REVOKE CREATE TABLE, CREATE VIEW, CREATE SYNONYM, CREATE PUBLIC SYNONYM
--     FROM PRY2205_ROL_D;

-- En una instalacion inicial, crear los roles:
-- CREATE ROLE PRY2205_ROL_D;
-- CREATE ROLE PRY2205_ROL_C;

GRANT PRY2205_ROL_D TO PRY2205_EFT_DES;
GRANT PRY2205_ROL_C TO PRY2205_EFT_CON;

-- Habilitacion de los esquemas para Database Actions / ORDS en Oracle Cloud.
BEGIN
    ORDS_ADMIN.ENABLE_SCHEMA(
        p_enabled => TRUE, p_schema => 'PRY2205_EFT',
        p_url_mapping_type => 'BASE_PATH',
        p_url_mapping_pattern => 'pry2205_eft',
        p_auto_rest_auth => TRUE);
    ORDS_ADMIN.ENABLE_SCHEMA(
        p_enabled => TRUE, p_schema => 'PRY2205_EFT_DES',
        p_url_mapping_type => 'BASE_PATH',
        p_url_mapping_pattern => 'pry2205_eft_des',
        p_auto_rest_auth => TRUE);
    ORDS_ADMIN.ENABLE_SCHEMA(
        p_enabled => TRUE, p_schema => 'PRY2205_EFT_CON',
        p_url_mapping_type => 'BASE_PATH',
        p_url_mapping_pattern => 'pry2205_eft_con',
        p_auto_rest_auth => TRUE);
    COMMIT;
END;
/

-- Verificacion de usuarios, roles y privilegios de sistema.
SELECT username, account_status, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username IN ('PRY2205_EFT','PRY2205_EFT_DES','PRY2205_EFT_CON')
ORDER BY username;

SELECT grantee, granted_role
FROM dba_role_privs
WHERE grantee IN ('PRY2205_EFT','PRY2205_EFT_DES','PRY2205_EFT_CON')
ORDER BY grantee, granted_role;

SELECT grantee, privilege
FROM dba_sys_privs
WHERE grantee IN ('PRY2205_EFT','PRY2205_EFT_DES','PRY2205_EFT_CON',
                  'PRY2205_ROL_D','PRY2205_ROL_C')
ORDER BY grantee, privilege;

SELECT username, tablespace_name, ROUND(max_bytes/1024/1024,2) AS cuota_mb
FROM dba_ts_quotas
WHERE username IN ('PRY2205_EFT','PRY2205_EFT_DES','PRY2205_EFT_CON')
ORDER BY username;

-- ============================================================================
-- BLOQUE 2 - PRY2205_EFT | CASO 1: MODELO, PRIVILEGIOS Y SINONIMOS
-- ============================================================================
SHOW USER;
SELECT USER AS usuario_actual FROM dual;

-- PRECONDICION: modelo del anexo creado y poblado por el propietario.
-- En una instalacion nueva, cambiar a esta conexion y cargar el script
-- oficial indicado en el encabezado ANTES de continuar.
-- En nuestra base se verificaron 15 tablas y 13 claves foraneas activas.
SELECT table_name FROM user_tables ORDER BY table_name;

SELECT constraint_type, status, COUNT(*) AS cantidad
FROM user_constraints
WHERE constraint_type IN ('P','R')
GROUP BY constraint_type,status
ORDER BY constraint_type,status;

SELECT 'PRODUCTO' tabla, COUNT(*) cantidad FROM producto
UNION ALL SELECT 'TIPO_TRANSACCION_TARJETA',COUNT(*) FROM tipo_transaccion_tarjeta
UNION ALL SELECT 'TIPO_CLIENTE',COUNT(*) FROM tipo_cliente
UNION ALL SELECT 'REGION',COUNT(*) FROM region
UNION ALL SELECT 'PROVINCIA',COUNT(*) FROM provincia
UNION ALL SELECT 'COMUNA',COUNT(*) FROM comuna
UNION ALL SELECT 'PROFESION_OFICIO',COUNT(*) FROM profesion_oficio
UNION ALL SELECT 'FORMA_PAGO',COUNT(*) FROM forma_pago
UNION ALL SELECT 'CLIENTE',COUNT(*) FROM cliente
UNION ALL SELECT 'TARJETA_CLIENTE',COUNT(*) FROM tarjeta_cliente
UNION ALL SELECT 'TRANSACCION_TARJETA_CLIENTE',COUNT(*) FROM transaccion_tarjeta_cliente
UNION ALL SELECT 'CUOTA_TRANSAC_TARJETA_CLIENTE',COUNT(*) FROM cuota_transac_tarjeta_cliente
UNION ALL SELECT 'PAGO_MENSUAL_TARJETA_CLIENTE',COUNT(*) FROM pago_mensual_tarjeta_cliente
UNION ALL SELECT 'COBRO_MENSUAL_TARJETA',COUNT(*) FROM cobro_mensual_tarjeta
UNION ALL SELECT 'ERROR_COBRO_MENSUAL_TARJETA',COUNT(*) FROM error_cobro_mensual_tarjeta;

-- Estadisticas para el optimizador.
BEGIN
    DBMS_STATS.GATHER_SCHEMA_STATS(
        ownname => 'PRY2205_EFT',
        estimate_percent => DBMS_STATS.AUTO_SAMPLE_SIZE,
        cascade => TRUE);
END;
/

-- Permisos por rol: solo las fuentes requeridas por el informe del caso 2.
GRANT SELECT ON cliente TO PRY2205_ROL_D;
GRANT SELECT ON tarjeta_cliente TO PRY2205_ROL_D;
GRANT SELECT ON transaccion_tarjeta_cliente TO PRY2205_ROL_D;
GRANT SELECT ON cuota_transac_tarjeta_cliente TO PRY2205_ROL_D;
GRANT SELECT ON pago_mensual_tarjeta_cliente TO PRY2205_ROL_D;
GRANT INSERT, DELETE ON cobro_mensual_tarjeta TO PRY2205_ROL_D;

-- Permiso directo y delegable: el desarrollador debe otorgar SELECT
-- al consultor. No se otorga WITH GRANT OPTION a un rol.
GRANT SELECT ON cobro_mensual_tarjeta TO PRY2205_EFT_DES WITH GRANT OPTION;

-- Sinonimos publicos para acceso de los otros esquemas.
-- Un sinonimo no otorga privilegios por si mismo.
CREATE OR REPLACE PUBLIC SYNONYM PANGO_CLIENTES FOR PRY2205_EFT.CLIENTE;
CREATE OR REPLACE PUBLIC SYNONYM PANGO_TARJETAS FOR PRY2205_EFT.TARJETA_CLIENTE;
CREATE OR REPLACE PUBLIC SYNONYM PANGO_TRANSACCIONES FOR PRY2205_EFT.TRANSACCION_TARJETA_CLIENTE;
CREATE OR REPLACE PUBLIC SYNONYM PANGO_CUOTAS FOR PRY2205_EFT.CUOTA_TRANSAC_TARJETA_CLIENTE;
CREATE OR REPLACE PUBLIC SYNONYM PANGO_PAGOS FOR PRY2205_EFT.PAGO_MENSUAL_TARJETA_CLIENTE;
CREATE OR REPLACE PUBLIC SYNONYM PANGO_COBROS FOR PRY2205_EFT.COBRO_MENSUAL_TARJETA;

-- Sinonimos privados: el propietario los utiliza al crear su vista.
CREATE OR REPLACE SYNONYM PRIV_CLIENTES FOR PRY2205_EFT.CLIENTE;
CREATE OR REPLACE SYNONYM PRIV_TARJETAS FOR PRY2205_EFT.TARJETA_CLIENTE;
CREATE OR REPLACE SYNONYM PRIV_TIPOS_CLIENTE FOR PRY2205_EFT.TIPO_CLIENTE;
CREATE OR REPLACE SYNONYM PRIV_PROFESIONES FOR PRY2205_EFT.PROFESION_OFICIO;
CREATE OR REPLACE SYNONYM PRIV_COMUNAS FOR PRY2205_EFT.COMUNA;
CREATE OR REPLACE SYNONYM PRIV_REGIONES FOR PRY2205_EFT.REGION;

SELECT grantee, table_name, privilege, grantable
FROM user_tab_privs_made
WHERE grantee IN ('PRY2205_ROL_D','PRY2205_ROL_C','PRY2205_EFT_DES')
ORDER BY grantee,table_name,privilege;

SELECT owner,synonym_name,table_owner,table_name
FROM all_synonyms
WHERE owner = 'PUBLIC' AND table_owner='PRY2205_EFT'
AND synonym_name LIKE 'PANGO_%'
ORDER BY synonym_name;

SELECT synonym_name,table_owner,table_name
FROM user_synonyms
WHERE synonym_name LIKE 'PRIV_%'
ORDER BY synonym_name;

-- ============================================================================
-- BLOQUE 3 - PRY2205_EFT_DES | CASO 2: INFORME DE COBRO MENSUAL
-- ============================================================================
SHOW USER;
SELECT USER AS usuario_actual FROM dual;
SELECT role FROM session_roles WHERE role='PRY2205_ROL_D';

-- Verificar acceso mediante sinonimos publicos.
SELECT 'CLIENTES' objeto, COUNT(*) registros FROM PANGO_CLIENTES
UNION ALL SELECT 'TARJETAS', COUNT(*) FROM PANGO_TARJETAS
UNION ALL SELECT 'TRANSACCIONES', COUNT(*) FROM PANGO_TRANSACCIONES
UNION ALL SELECT 'CUOTAS', COUNT(*) FROM PANGO_CUOTAS
UNION ALL SELECT 'PAGOS', COUNT(*) FROM PANGO_PAGOS
UNION ALL SELECT 'COBROS', COUNT(*) FROM PANGO_COBROS;

-- PARAMETRO YYYYMM: usar el valor 202403 para la simulacion solicitada.
-- SQL Developer escritorio: ejecutar con F5, definiendo el periodo aqui.
-- En Database Actions, si DEFINE no esta disponible, reemplazar
-- cada &PERIODO por el valor ingresado o usar un bind numerico :periodo
-- en lugar de TO_NUMBER('&PERIODO').
DEFINE PERIODO = 202403

-- Control de calidad del periodo y datos de la fuente.
-- ANNO_MES_PAGO contiene 201801-201803, pero las fechas reales son de 2024.
-- Se filtra por FECHA_VENCIMIENTO y FECHA_VENC_CUOTA, no por ese codigo.
SELECT anno_mes_pago, TO_CHAR(fecha_vencimiento,'YYYYMM') AS periodo_vencimiento,
       COUNT(*) AS cantidad, SUM(monto_total_pagar) AS total_cobrado,
       SUM(monto_pagado) AS total_pagado, SUM(saldo_por_pagar) AS saldo_pendiente
FROM PANGO_PAGOS
GROUP BY anno_mes_pago, TO_CHAR(fecha_vencimiento,'YYYYMM')
ORDER BY anno_mes_pago, periodo_vencimiento;

-- Carga parametrizada por mes. Se usa INSERT ... SELECT, sin clausula WITH.
-- Agregacion de cuotas por tarjeta y mes: evita multiplicar valores
-- cuando hay varias transacciones o cuotas para una misma tarjeta.
-- El saldo anterior considera vencimientos anteriores al mes de proceso.
-- El cupo posterior simula que el valor de cuota del mes ya esta pagado.
-- FECHA_ULTIMO_PAGO en el modelo oficial es NOT NULL. Se usa la ultima
-- fecha registrada en PANGO_PAGOS hasta el cierre del mes, aunque
-- MONTO_PAGADO sea 0. No equivale siempre a un pago efectivo.
-- Los registros del periodo ya cargados se omiten para evitar duplicados.

INSERT INTO PANGO_COBROS (
    fecha_proceso, nro_tarjeta, run_cliente, nombre_cliente,
    cupo_total_asignado, cupo_disponible_antes_pago, valor_pago_mes,
    saldo_pago_mes_ant, valor_total_pagar_mes,
    cupo_disponible_dp_pago, fecha_ultimo_pago
)
SELECT
    TO_NUMBER(TO_CHAR(f.periodo,'YYYYMM')) AS fecha_proceso,
    t.nro_tarjeta AS nro_tarjeta,
    TO_CHAR(c.numrun,'FM9999999990') || '-' || UPPER(c.dvrun) AS run_cliente,
    TRIM(c.pnombre) || ' ' || TRIM(c.appaterno) AS nombre_cliente,
    ROUND(t.cupo_compra + t.cupo_super_avance) AS cupo_total_asignado,
    ROUND(t.cupo_disp_compra + t.cupo_disp_sp_avance) AS cupo_disponible_antes_pago,
    ROUND(q.valor_pago_mes) AS valor_pago_mes,
    NVL((SELECT ROUND(SUM(p.saldo_por_pagar))
         FROM PANGO_PAGOS p
         WHERE p.nro_tarjeta = t.nro_tarjeta
           AND p.fecha_vencimiento < f.periodo
           AND p.fecha_pago < ADD_MONTHS(f.periodo,1)),0) AS saldo_pago_mes_ant,
    ROUND(q.valor_pago_mes) +
    NVL((SELECT ROUND(SUM(p.saldo_por_pagar))
         FROM PANGO_PAGOS p
         WHERE p.nro_tarjeta = t.nro_tarjeta
           AND p.fecha_vencimiento < f.periodo
           AND p.fecha_pago < ADD_MONTHS(f.periodo,1)),0) AS valor_total_pagar_mes,
    ROUND(t.cupo_disp_compra + t.cupo_disp_sp_avance +
          q.valor_pago_mes) AS cupo_disponible_dp_pago,
    (SELECT MAX(p.fecha_pago)
     FROM PANGO_PAGOS p
     WHERE p.nro_tarjeta = t.nro_tarjeta
       AND p.fecha_pago < ADD_MONTHS(f.periodo,1)) AS fecha_ultimo_pago
FROM PANGO_CLIENTES c
JOIN PANGO_TARJETAS t ON t.numrun = c.numrun
CROSS JOIN (
    SELECT TO_DATE(TO_CHAR(TO_NUMBER('&PERIODO'),'FM000000') || '01',
                   'YYYYMMDD') AS periodo
    FROM dual
) f
JOIN (
    SELECT nro_tarjeta, TRUNC(fecha_venc_cuota,'MM') AS periodo,
           SUM(valor_cuota) AS valor_pago_mes
    FROM PANGO_CUOTAS
    GROUP BY nro_tarjeta, TRUNC(fecha_venc_cuota,'MM')
) q ON q.nro_tarjeta = t.nro_tarjeta AND q.periodo = f.periodo
WHERE NOT EXISTS (
    SELECT 1 FROM PANGO_COBROS x
    WHERE x.fecha_proceso = TO_NUMBER(TO_CHAR(f.periodo,'YYYYMM'))
      AND x.nro_tarjeta = t.nro_tarjeta
)
ORDER BY fecha_proceso, nro_tarjeta;

-- Confirmar la carga.
COMMIT;

-- Presentacion ordenada del periodo.
SELECT fecha_proceso, nro_tarjeta, run_cliente, nombre_cliente,
       cupo_total_asignado, cupo_disponible_antes_pago, valor_pago_mes,
       saldo_pago_mes_ant, valor_total_pagar_mes, cupo_disponible_dp_pago,
       fecha_ultimo_pago
FROM PANGO_COBROS
WHERE fecha_proceso = TO_NUMBER('&PERIODO')
ORDER BY fecha_proceso, nro_tarjeta;

-- Resultado verificado para marzo 2024:
-- 20 filas, 20 tarjetas, cuotas $2.042.180, saldo anterior $0,
-- total a cobrar $2.042.180, 20 fechas registradas.
SELECT fecha_proceso, COUNT(*) AS total_registros,
       COUNT(DISTINCT nro_tarjeta) AS total_tarjetas,
       SUM(valor_pago_mes) AS total_cuotas,
       SUM(saldo_pago_mes_ant) AS total_saldo_anterior,
       SUM(valor_total_pagar_mes) AS total_cobrar,
       COUNT(fecha_ultimo_pago) AS fechas_registradas
FROM PANGO_COBROS
WHERE fecha_proceso = TO_NUMBER('&PERIODO')
GROUP BY fecha_proceso
ORDER BY fecha_proceso;

-- Concesion directa del desarrollador al consultor, exigida por el caso 2.
GRANT SELECT ON PRY2205_EFT.COBRO_MENSUAL_TARJETA TO PRY2205_EFT_CON;

SELECT grantor,grantee,table_schema,table_name,privilege,grantable
FROM all_tab_privs
WHERE grantor='PRY2205_EFT_DES'
AND grantee='PRY2205_EFT_CON'
AND table_name='COBRO_MENSUAL_TARJETA';

-- Prueba negativa (ejecutar individualmente si se desea demostrar):
-- SELECT COUNT(*) FROM PRY2205_EFT.PRODUCTO; -- acceso no autorizado

UNDEFINE PERIODO

-- ============================================================================
-- BLOQUE 4 - PRY2205_EFT | CASO 3.1: VISTA DE CLIENTES
-- ============================================================================
SHOW USER;
SELECT USER AS usuario_actual FROM dual;

-- Una fila por cliente. MIN permite elegir una tarjeta de manera
-- determinista, si existen varias asociadas al mismo cliente.
-- LEFT JOIN conserva al cliente incluso si no tiene tarjeta asociada.
-- La comuna se identifica mediante las tres columnas de su clave compuesta.
CREATE OR REPLACE VIEW VW_INFO_CLIENTE_COMPLETA AS
SELECT
    ROW_NUMBER() OVER (ORDER BY c.numrun) AS nro,
    TO_CHAR(c.numrun,'FM99G999G999','NLS_NUMERIC_CHARACTERS='',.''')
        || '-' || UPPER(c.dvrun) AS run_cliente,
    INITCAP(TRIM(c.pnombre) || ' ' || TRIM(c.appaterno)) AS nombre_cliente,
    tc.nombre_tipo_cliente AS nombre_tipo_cliente,
    po.nombre_prof_ofic AS profesion,
    co.nombre_comuna AS nombre_comuna,
    r.nombre_region AS nombre_region,
    CASE
        WHEN c.cod_tipo_cliente BETWEEN 10 AND 20 THEN 'ALTO INGRESO'
        WHEN c.cod_tipo_cliente = 30 THEN 'MEDIO INGRESO'
        ELSE 'BAJO INGRESO'
    END AS segmento_ingreso,
    t.numero_tarjeta AS numero_tarjeta
FROM PRIV_CLIENTES c
LEFT JOIN PRIV_TIPOS_CLIENTE tc ON tc.cod_tipo_cliente = c.cod_tipo_cliente
LEFT JOIN PRIV_PROFESIONES po ON po.cod_prof_ofic = c.cod_prof_ofic
LEFT JOIN PRIV_COMUNAS co ON co.cod_region = c.cod_region
                        AND co.cod_provincia = c.cod_provincia
                        AND co.cod_comuna = c.cod_comuna
LEFT JOIN PRIV_REGIONES r ON r.cod_region = c.cod_region
LEFT JOIN (
    SELECT numrun, MIN(nro_tarjeta) AS numero_tarjeta
    FROM PRIV_TARJETAS
    GROUP BY numrun
) t ON t.numrun = c.numrun
WITH READ ONLY;

GRANT SELECT ON VW_INFO_CLIENTE_COMPLETA TO PRY2205_ROL_C;

-- Sinonimo publico para que el consultor no requiera el nombre calificado.
CREATE OR REPLACE PUBLIC SYNONYM PANGO_INFO_CLIENTE
    FOR PRY2205_EFT.VW_INFO_CLIENTE_COMPLETA;

-- Consultas de comprobacion del propietario.
SELECT view_name, read_only FROM user_views
WHERE view_name='VW_INFO_CLIENTE_COMPLETA';

SELECT * FROM VW_INFO_CLIENTE_COMPLETA ORDER BY nro;

SELECT COUNT(*) AS total_clientes,
       COUNT(DISTINCT run_cliente) AS clientes_unicos,
       COUNT(DISTINCT numero_tarjeta) AS tarjetas_unicas,
       MIN(nro) AS primer_correlativo,
       MAX(nro) AS ultimo_correlativo
FROM VW_INFO_CLIENTE_COMPLETA;

SELECT segmento_ingreso, COUNT(*) AS cantidad
FROM VW_INFO_CLIENTE_COMPLETA
GROUP BY segmento_ingreso
ORDER BY segmento_ingreso;

-- ============================================================================
-- BLOQUE 5 - PRY2205_EFT | CASO 3.2: PLANES E INDICE
-- ============================================================================
SHOW USER;
SELECT USER AS usuario_actual FROM dual;

-- IMPORTANTE: ejecutar el plan ANTES solo si aun no existe el indice.
-- En la base de entrega ya existe; usar la evidencia original del plan
-- anterior en vez de eliminar el indice o atribuirle un falso plan previo.
SELECT index_name,table_name,status FROM user_indexes
WHERE index_name='IDX_EFT_TARJETA_RUN_NRO';

EXPLAIN PLAN SET STATEMENT_ID = 'EFT_ANTES' FOR
SELECT * FROM VW_INFO_CLIENTE_COMPLETA ORDER BY nro;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE','EFT_ANTES','ALL'));

-- Indice compuesto: permite obtener numrun y nro_tarjeta directamente del
-- indice, favoreciendo la agrupacion por cliente y seleccion de MIN.
-- Ejecutar CREATE solo en la primera implementacion.
CREATE INDEX IDX_EFT_TARJETA_RUN_NRO
ON TARJETA_CLIENTE (numrun, nro_tarjeta);

BEGIN
    DBMS_STATS.GATHER_INDEX_STATS(
        ownname => 'PRY2205_EFT',
        indname => 'IDX_EFT_TARJETA_RUN_NRO');
END;
/

EXPLAIN PLAN SET STATEMENT_ID = 'EFT_DESPUES' FOR
SELECT * FROM VW_INFO_CLIENTE_COMPLETA ORDER BY nro;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE','EFT_DESPUES','ALL'));

-- Evidencia obtenida de la implementacion original:
-- ANTES:   plan hash 1673768669; costo estimado 21; 6 accesos FULL a tablas.
-- DESPUES: plan hash 3751022533; costo estimado 18; 5 accesos FULL a tablas.
-- El acceso a TARJETA_CLIENTE cambia a INDEX FULL SCAN del nuevo indice.
-- Reduccion relativa de costo estimado: (21-18)/21 = 14,29%.
-- El costo de Oracle es una estimacion, no una medicion de tiempo real.
-- Los planes pueden cambiar segun estadisticas, volumen y version.

SELECT index_name,table_name,column_name,column_position
FROM user_ind_columns
WHERE index_name='IDX_EFT_TARJETA_RUN_NRO'
ORDER BY column_position;

SELECT COUNT(*) AS total_clientes,
       COUNT(DISTINCT run_cliente) AS clientes_unicos,
       COUNT(DISTINCT numero_tarjeta) AS tarjetas_unicas,
       MIN(nro) AS primer_correlativo,
       MAX(nro) AS ultimo_correlativo
FROM VW_INFO_CLIENTE_COMPLETA;

SELECT q.tablespace_name,
       ROUND(q.bytes/1024/1024,2) AS utilizado_mb,
       ROUND(q.max_bytes/1024/1024,2) AS cuota_mb,
       ROUND(100*q.bytes/NULLIF(q.max_bytes,0),2) AS porcentaje_uso,
       ROUND((q.max_bytes-q.bytes)/1024/1024,2) AS disponible_mb
FROM user_ts_quotas q
WHERE q.tablespace_name='DATA';

-- ============================================================================
-- BLOQUE 6 - PRY2205_EFT_CON | CONSULTA DE INFORMES
-- ============================================================================
SHOW USER;
SELECT USER AS usuario_actual FROM dual;

SELECT role FROM session_roles WHERE role='PRY2205_ROL_C';

-- Caso 2: acceso otorgado por PRY2205_EFT_DES.
-- Parametrizar tambien el informe del consultor.
DEFINE PERIODO = 202403

SELECT fecha_proceso,nro_tarjeta,run_cliente,nombre_cliente,
       cupo_total_asignado,cupo_disponible_antes_pago,valor_pago_mes,
       saldo_pago_mes_ant,valor_total_pagar_mes,cupo_disponible_dp_pago,
       fecha_ultimo_pago
FROM PANGO_COBROS
WHERE fecha_proceso = TO_NUMBER('&PERIODO')
ORDER BY fecha_proceso, valor_total_pagar_mes, nro_tarjeta;

UNDEFINE PERIODO

-- Caso 3.1: acceso de lectura por el rol PRY2205_ROL_C.
-- Consulta calificada verificada originalmente:
SELECT * FROM PRY2205_EFT.VW_INFO_CLIENTE_COMPLETA ORDER BY nro;

-- Consulta por sinonimo publico creada en el bloque 4.
SELECT * FROM PANGO_INFO_CLIENTE ORDER BY nro;

-- Validacion sin exponer informacion individual.
SELECT COUNT(*) AS total_clientes,
       COUNT(DISTINCT run_cliente) AS clientes_unicos,
       COUNT(DISTINCT numero_tarjeta) AS tarjetas_unicas,
       MIN(nro) AS primer_correlativo,
       MAX(nro) AS ultimo_correlativo
FROM PANGO_INFO_CLIENTE;

-- Pruebas negativas; ejecutar una a una al demostrar menor privilegio.
-- Se espera que Oracle rechace las operaciones. No modifican filas.
-- SELECT COUNT(*) FROM PANGO_CLIENTES;        -- sin SELECT sobre tabla base
-- DELETE FROM PANGO_COBROS WHERE 1=0;         -- sin DELETE
-- DELETE FROM PANGO_INFO_CLIENTE WHERE 1=0;    -- sin DELETE / vista READ ONLY

-- ============================================================================
-- FIN - SEMANA 9 / EFT FORMA B
-- ============================================================================
