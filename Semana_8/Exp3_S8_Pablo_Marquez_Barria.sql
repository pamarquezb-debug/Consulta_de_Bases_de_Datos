-- ============================================================================
-- DUOC UC | PRY2205 - Consulta de Bases de Datos
-- Semana 8 - Forma B | Aplicando control de acceso a bases de datos
-- Caso de estudio: DBMS COLLEGE | Oracle Cloud / Database Actions
-- ============================================================================
-- Ejecutar las secciones por separado y cambiar de conexion cuando se indique.
-- Instalacion nueva: ADMIN -> USER1 -> USER2 -> USER1.
-- No ejecutar todo el archivo sobre el entorno ya resuelto: contiene CREATE.
-- No se incluyen contrasenas reales. Sustituir los marcadores antes de crear usuarios.
-- El esquema y poblado son un requisito previo a los GRANT sobre tablas.
-- Se puede usar el archivo auxiliar PRY2205_S8_Esquema_Poblado_Bloques.sql
-- (adaptacion del script entregado por DUOC), en un esquema vacio.
-- ============================================================================

-- ============================================================================
-- SECCION 1 | ADMIN | CASO 1: Usuarios, roles y privilegios de sistema
-- ============================================================================
SELECT USER AS usuario_conectado FROM dual;

CREATE USER PRY2205_USER1 IDENTIFIED BY "REEMPLAZAR_CLAVE_USER1"
    DEFAULT TABLESPACE DATA QUOTA 100M ON DATA;
CREATE USER PRY2205_USER2 IDENTIFIED BY "REEMPLAZAR_CLAVE_USER2"
    DEFAULT TABLESPACE DATA;

CREATE ROLE PRY2205_ROL_D;
CREATE ROLE PRY2205_ROL_P;

GRANT CREATE SESSION TO PRY2205_USER1;
GRANT CREATE SESSION TO PRY2205_USER2;
GRANT CREATE TABLE, CREATE VIEW, CREATE SYNONYM, CREATE PUBLIC SYNONYM
    TO PRY2205_ROL_D;
GRANT CREATE SEQUENCE, CREATE PROCEDURE, CREATE ROLE TO PRY2205_ROL_P;
GRANT PRY2205_ROL_D TO PRY2205_USER1;
GRANT PRY2205_ROL_P TO PRY2205_USER2;
-- El propietario puede crear indices sobre sus propias tablas sin CREATE ANY INDEX.

-- Habilitar acceso a Database Actions mediante ORDS (Oracle Cloud).
BEGIN
    ORDS_ADMIN.ENABLE_SCHEMA(p_enabled => TRUE, p_schema => 'PRY2205_USER1',
        p_url_mapping_type => 'BASE_PATH', p_url_mapping_pattern => 'pry2205_user1',
        p_auto_rest_auth => TRUE);
    ORDS_ADMIN.ENABLE_SCHEMA(p_enabled => TRUE, p_schema => 'PRY2205_USER2',
        p_url_mapping_type => 'BASE_PATH', p_url_mapping_pattern => 'pry2205_user2',
        p_auto_rest_auth => TRUE);
    COMMIT;
END;
/

SELECT grantee, granted_role, default_role FROM dba_role_privs
WHERE grantee IN ('PRY2205_USER1','PRY2205_USER2') ORDER BY grantee;
SELECT grantee, privilege FROM dba_sys_privs
WHERE grantee IN ('PRY2205_USER1','PRY2205_USER2','PRY2205_ROL_D','PRY2205_ROL_P')
ORDER BY grantee, privilege;

-- ============================================================================
-- SECCION 2 | PRY2205_USER1 | CASO 1: Objetos, permisos y sinonimos
-- ============================================================================
-- CAMBIAR CONEXION a PRY2205_USER1.
-- ANTES de continuar: ejecutar el esquema/poblado auxiliar (14 tablas, 1294 filas)
-- si se trata de una instalacion nueva. No volver a poblar si ya existe.
SELECT USER AS usuario_conectado FROM dual;

GRANT SELECT ON ALUMNO TO PRY2205_ROL_P;
GRANT SELECT ON CARRERA TO PRY2205_ROL_P;
GRANT SELECT ON LIBRO TO PRY2205_ROL_P;
GRANT SELECT ON PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON REBAJA_MULTA TO PRY2205_ROL_P;
GRANT SELECT ON VALOR_MULTA_PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT, INSERT ON DETALLE_PRESTAMO_MENSUAL TO PRY2205_ROL_P;

CREATE PUBLIC SYNONYM BIB_ALUMNO FOR PRY2205_USER1.ALUMNO;
CREATE PUBLIC SYNONYM BIB_CARRERA FOR PRY2205_USER1.CARRERA;
CREATE PUBLIC SYNONYM BIB_LIBRO FOR PRY2205_USER1.LIBRO;
CREATE PUBLIC SYNONYM BIB_PRESTAMO FOR PRY2205_USER1.PRESTAMO;
CREATE PUBLIC SYNONYM BIB_REBAJA_MULTA FOR PRY2205_USER1.REBAJA_MULTA;
CREATE PUBLIC SYNONYM BIB_VALOR_MULTA FOR PRY2205_USER1.VALOR_MULTA_PRESTAMO;
CREATE PUBLIC SYNONYM BIB_DETALLE_PRESTAMO FOR PRY2205_USER1.DETALLE_PRESTAMO_MENSUAL;

CREATE SYNONYM RES_ALUMNO FOR PRY2205_USER1.ALUMNO;
CREATE SYNONYM RES_CARRERA FOR PRY2205_USER1.CARRERA;
CREATE SYNONYM RES_DETALLE_PRESTAMO FOR PRY2205_USER1.DETALLE_PRESTAMO_MENSUAL;

SELECT grantee, table_name, privilege FROM user_tab_privs_made
WHERE grantee = 'PRY2205_ROL_P' ORDER BY table_name, privilege;
SELECT owner, synonym_name, table_owner, table_name FROM all_synonyms
WHERE owner = 'PUBLIC' AND table_owner = 'PRY2205_USER1' ORDER BY synonym_name;
SELECT synonym_name, table_owner, table_name FROM user_synonyms
WHERE synonym_name LIKE 'RES_%' ORDER BY synonym_name;

-- ============================================================================
-- SECCION 3 | PRY2205_USER2 | CASOS 1 y 2: Validacion e informe mensual
-- ============================================================================
-- CAMBIAR CONEXION a PRY2205_USER2.
SELECT USER AS usuario_conectado FROM dual;
SELECT role FROM session_roles;
SELECT 'ALUMNO' AS tabla, COUNT(*) AS registros FROM BIB_ALUMNO
UNION ALL SELECT 'CARRERA', COUNT(*) FROM BIB_CARRERA
UNION ALL SELECT 'LIBRO', COUNT(*) FROM BIB_LIBRO
UNION ALL SELECT 'PRESTAMO', COUNT(*) FROM BIB_PRESTAMO
UNION ALL SELECT 'REBAJA_MULTA', COUNT(*) FROM BIB_REBAJA_MULTA
UNION ALL SELECT 'VALOR_MULTA', COUNT(*) FROM BIB_VALOR_MULTA
UNION ALL SELECT 'DETALLE_PRESTAMO', COUNT(*) FROM BIB_DETALLE_PRESTAMO
ORDER BY 1;

-- Pruebas negativas: ejecutar por separado si se desea reproducir ORA-00942.
-- SELECT COUNT(*) FROM PRY2205_USER1.EMPLEADO;
-- SELECT COUNT(*) FROM PRY2205_USER1.EDITORIAL;
-- Prueba de INSERT con rollback, solo en esquema nuevo y detalle vacio.
-- SAVEPOINT prueba_seguridad;
-- INSERT INTO BIB_DETALLE_PRESTAMO VALUES (999999, TO_CHAR(SYSDATE,'MM/YYYY'),
--     99999, 'LIBRO DE PRUEBA', 'E001', 'ALUMNO DE PRUEBA', 'CARRERA DE PRUEBA', 0, 0);
-- SELECT COUNT(*) AS registros_prueba FROM BIB_DETALLE_PRESTAMO;
-- ROLLBACK TO prueba_seguridad;
-- SELECT COUNT(*) AS registros_finales FROM BIB_DETALLE_PRESTAMO;

-- CASO 2: Secuencia y periodo dinamico (mismo mes del anio anterior).
CREATE SEQUENCE SEQ_DET_PRESTAMO_MENSUAL START WITH 1 INCREMENT BY 1 NOCACHE NOCYCLE;
SELECT sequence_name, min_value, increment_by, last_number, cache_size, cycle_flag
FROM user_sequences WHERE sequence_name = 'SEQ_DET_PRESTAMO_MENSUAL';

SELECT TO_CHAR(SYSDATE, 'MM/YYYY') AS fecha_proceso,
       TO_CHAR(ADD_MONTHS(SYSDATE, -12), 'MM/YYYY') AS periodo_analizado,
       TO_CHAR(ADD_MONTHS(TRUNC(SYSDATE,'MM'),-12),'DD/MM/YYYY') AS fecha_desde,
       TO_CHAR(LAST_DAY(ADD_MONTHS(SYSDATE,-12)),'DD/MM/YYYY') AS fecha_hasta
FROM dual;

-- IMPORTANTE: validar el SELECT siguiente antes de ejecutar el INSERT.
-- La tabla original de multas contiene dos tramos para 3 dias y ninguno para 6.
-- Se conservan los datos de DUOC: la subconsulta retorna NULL si no hay
-- exactamente un tramo aplicable. No ejecutar INSERT si hay multas NULL
-- o dias de atraso NULL (prestamos pendientes). Resolver antes de continuar.
-- En diciembre 2026 se validaron 3 prestamos, multas 0, 2000 y 5000.
SELECT
    d.fecha_proceso,
    d.prestamoid,
    d.libro,
    d.ejemplarid,
    d.alumno,
    d.carrera,
    d.dias_atraso_devolucion,
    CASE
        WHEN d.dias_atraso_devolucion = 0 THEN 0
        ELSE ROUND(
            (SELECT CASE WHEN COUNT(*) = 1 THEN MAX(m.valor_multa) END
             FROM BIB_VALOR_MULTA m
             WHERE d.dias_atraso_devolucion
                   BETWEEN m.cant_dias_ini AND m.cant_dias_ter)
            * (1 - d.porcentaje_rebaja / 100)
        )
    END AS valor_multa
FROM (
    SELECT
        TO_CHAR(SYSDATE, 'MM/YYYY') AS fecha_proceso,
        p.prestamoid,
        l.nombre_libro AS libro,
        p.ejemplarid,
        a.nombre || ' ' || a.apaterno || ' ' || a.amaterno AS alumno,
        c.descripcion AS carrera,
        GREATEST(TRUNC(p.fecha_entrega) - TRUNC(p.fecha_termino), 0)
            AS dias_atraso_devolucion,
        NVL(r.porc_rebaja_multa, 0) AS porcentaje_rebaja
    FROM BIB_PRESTAMO p
    INNER JOIN BIB_LIBRO l ON l.libroid = p.libroid
    INNER JOIN BIB_ALUMNO a ON a.alumnoid = p.alumnoid
    INNER JOIN BIB_CARRERA c ON c.carreraid = a.carreraid
    LEFT JOIN BIB_REBAJA_MULTA r ON r.carreraid = c.carreraid
    WHERE p.fecha_inicio >= ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -12)
      AND p.fecha_inicio < ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -11)
) d
ORDER BY d.prestamoid;

-- Almacenamiento del informe. Ejecutar solo tras validar el SELECT anterior.
-- NOT EXISTS evita duplicar un prestamo del mismo periodo en ejecuciones sucesivas.
INSERT INTO BIB_DETALLE_PRESTAMO (
    correlativo, fecha_proceso, prestamoid, libro, ejemplarid, alumno,
    carrera, dias_atraso_devolucion, valor_multa
)
SELECT
    SEQ_DET_PRESTAMO_MENSUAL.NEXTVAL,
    d.fecha_proceso,
    d.prestamoid,
    d.libro,
    d.ejemplarid,
    d.alumno,
    d.carrera,
    d.dias_atraso_devolucion,
    CASE
        WHEN d.dias_atraso_devolucion = 0 THEN 0
        ELSE ROUND(
            (SELECT CASE WHEN COUNT(*) = 1 THEN MAX(m.valor_multa) END
             FROM BIB_VALOR_MULTA m
             WHERE d.dias_atraso_devolucion
                   BETWEEN m.cant_dias_ini AND m.cant_dias_ter)
            * (1 - d.porcentaje_rebaja / 100)
        )
    END AS valor_multa
FROM (
    SELECT
        TO_CHAR(SYSDATE, 'MM/YYYY') AS fecha_proceso,
        p.prestamoid,
        l.nombre_libro AS libro,
        p.ejemplarid,
        a.nombre || ' ' || a.apaterno || ' ' || a.amaterno AS alumno,
        c.descripcion AS carrera,
        GREATEST(TRUNC(p.fecha_entrega) - TRUNC(p.fecha_termino), 0)
            AS dias_atraso_devolucion,
        NVL(r.porc_rebaja_multa, 0) AS porcentaje_rebaja
    FROM BIB_PRESTAMO p
    INNER JOIN BIB_LIBRO l ON l.libroid = p.libroid
    INNER JOIN BIB_ALUMNO a ON a.alumnoid = p.alumnoid
    INNER JOIN BIB_CARRERA c ON c.carreraid = a.carreraid
    LEFT JOIN BIB_REBAJA_MULTA r ON r.carreraid = c.carreraid
    WHERE p.fecha_inicio >= ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -12)
      AND p.fecha_inicio < ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -11)
) d
WHERE NOT EXISTS (
    SELECT 1 FROM BIB_DETALLE_PRESTAMO dp
    WHERE dp.fecha_proceso = d.fecha_proceso AND dp.prestamoid = d.prestamoid
);
COMMIT;
SELECT * FROM BIB_DETALLE_PRESTAMO ORDER BY correlativo;

-- ============================================================================
-- SECCION 4 | PRY2205_USER1 | CASOS 3.1 y 3.2: Vista e indice
-- ============================================================================
-- CAMBIAR CONEXION a PRY2205_USER1.
SELECT USER AS usuario_conectado FROM dual;

-- CASO 3.1: Agrupaciones independientes para evitar multiplicar registros.
-- El detalle no tiene ALUMNOID: COUNT(DISTINCT alumno) usa el nombre completo.
-- Posibles homonimos y multiples devoluciones de un mismo alumno son limites
-- del criterio empleado; las devoluciones se cuentan por prestamo.
-- La vista presenta solo el periodo vigente y es de solo lectura.
CREATE OR REPLACE VIEW VW_RESUMEN_PRESTAMO_MENSUAL AS
SELECT
    ROW_NUMBER() OVER (ORDER BY d.carrera) AS correlativo,
    d.fecha_proceso, d.carrera, a.total_alumnos_carrera,
    d.total_alumnos_solic_libro, d.total_devol_en_plazo,
    d.total_devol_fuera_plazo, d.valor_total_multa
FROM (
    SELECT c.descripcion AS carrera, COUNT(a.alumnoid) AS total_alumnos_carrera
    FROM RES_CARRERA c
    INNER JOIN RES_ALUMNO a ON a.carreraid = c.carreraid
    GROUP BY c.descripcion
) a
INNER JOIN (
    SELECT fecha_proceso, carrera,
        COUNT(DISTINCT alumno) AS total_alumnos_solic_libro,
        SUM(CASE WHEN dias_atraso_devolucion = 0 THEN 1 ELSE 0 END)
            AS total_devol_en_plazo,
        SUM(CASE WHEN dias_atraso_devolucion > 0 THEN 1 ELSE 0 END)
            AS total_devol_fuera_plazo,
        SUM(NVL(valor_multa, 0)) AS valor_total_multa
    FROM RES_DETALLE_PRESTAMO
    WHERE fecha_proceso = TO_CHAR(SYSDATE, 'MM/YYYY')
    GROUP BY fecha_proceso, carrera
) d ON d.carrera = a.carrera
WITH READ ONLY;

SELECT view_name, read_only FROM user_views
WHERE view_name = 'VW_RESUMEN_PRESTAMO_MENSUAL';
SELECT * FROM VW_RESUMEN_PRESTAMO_MENSUAL ORDER BY carrera;

-- CASO 3.2: Plan ANTES de crear el indice. En esquema nuevo, sin el indice.
-- Usar la misma consulta y condiciones para comparar ambos planes.
EXPLAIN PLAN SET STATEMENT_ID = 'S8_ANTES' FOR
SELECT * FROM VW_RESUMEN_PRESTAMO_MENSUAL ORDER BY carrera;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE','S8_ANTES','TYPICAL'));

-- Indice B-tree compuesto: carreraid para el JOIN, alumnoid para el COUNT.
CREATE INDEX IDX_ALUMNO_CARRERA_ALUMNO ON ALUMNO (carreraid, alumnoid);
SELECT index_name, index_type, uniqueness, status FROM user_indexes
WHERE index_name = 'IDX_ALUMNO_CARRERA_ALUMNO';

-- Plan DESPUES de crear el indice, sin hints.
EXPLAIN PLAN SET STATEMENT_ID = 'S8_IDX_ALUMNO' FOR
SELECT * FROM VW_RESUMEN_PRESTAMO_MENSUAL ORDER BY carrera;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE','S8_IDX_ALUMNO','TYPICAL'));

-- Validacion final: mismos resultados e indice con las columnas esperadas.
SELECT * FROM VW_RESUMEN_PRESTAMO_MENSUAL ORDER BY carrera;
SELECT index_name, table_name, column_name, column_position
FROM user_ind_columns WHERE index_name = 'IDX_ALUMNO_CARRERA_ALUMNO'
ORDER BY column_position;

-- Evidencia obtenida en Oracle Cloud, periodo 12/2026:
-- Antes:   plan hash 2135570424, costo total 10, TABLE ACCESS FULL ALUMNO (3).
-- Despues: plan hash 3979148538, costo total 8, INDEX FULL SCAN
--          IDX_ALUMNO_CARRERA_ALUMNO (1), sin acceso directo a ALUMNO.
-- Reduccion del costo estimado: (10 - 8) / 10 * 100 = 20%.
-- El costo estimado no equivale a una medicion del tiempo real.
-- Los planes pueden variar con estadisticas, version y volumen de datos.
-- Las estadisticas iniciales del detalle se recopilaron antes de insertar el informe.
-- Resultado de la vista: 3 carreras, 14 alumnos, 3 solicitantes,
-- 1 devolucion en plazo, 2 fuera de plazo y $7000 de multas.
-- FIN
