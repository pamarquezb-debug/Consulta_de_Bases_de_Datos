-- ============================================================================
-- DUOC UC | PRY2205 - Consulta de Bases de Datos
-- Semana 7 - Optimizando consultas SQL
-- Caso de estudio: SpaceLive Producciones
-- Esquema: PRY2205_S7
-- ============================================================================
-- Requisito previo: ejecutar el script de creacion y poblado del esquema.
-- Ejecutar como PRY2205_S7 en un esquema recien preparado, sin los indices
-- de esta solucion, para reproducir la comparacion de planes antes y despues.
-- No ejecutar nuevamente todo el archivo sobre el esquema ya resuelto:
-- los CREATE INDEX fallarian si los indices ya existen.
-- ============================================================================

-- ============================================================================
-- CASO 1 - Bonificacion de trabajadores
-- ============================================================================

-- 1. Sinónimos privados requeridos.
CREATE OR REPLACE SYNONYM syn_trabajador FOR trabajador;
CREATE OR REPLACE SYNONYM syn_bono_antiguedad FOR bono_antiguedad;
CREATE OR REPLACE SYNONYM syn_tickets_concierto FOR tickets_concierto;

-- 2. Generación del detalle con la secuencia SEQ_DET_BONIF.
-- Los trabajadores sin tickets se conservan mediante LEFT JOIN.
-- Si no existe un rango de antigüedad aplicable, se conserva el sueldo base.
-- Una fecha de nacimiento nula no permite acreditar la edad requerida.
-- NOT EXISTS evita duplicados al repetir el INSERT, pero no actualiza
-- los resultados previamente almacenados.
INSERT INTO detalle_bonificaciones_trabajador (
    num,
    rut,
    nombre_trabajador,
    sueldo_base,
    num_ticket,
    direccion,
    sistema_salud,
    monto,
    bonif_x_ticket,
    simulacion_x_ticket,
    simulacion_antiguedad
)
SELECT
    seq_det_bonif.NEXTVAL,
    TO_CHAR(t.numrut) || '-' || UPPER(t.dvrut) AS rut,
    INITCAP(TRIM(t.nombre || ' ' || t.appaterno || ' ' || t.apmaterno))
        AS nombre_trabajador,
    TO_CHAR(t.sueldo_base,
        'FM$999G999G990', 'NLS_NUMERIC_CHARACTERS='',.''') AS sueldo_base,
    NVL(TO_CHAR(tc.nro_ticket), 'No hay info') AS num_ticket,
    INITCAP(t.direccion) AS direccion,
    UPPER(i.nombre_isapre) AS sistema_salud,
    TO_CHAR(NVL(tc.monto_ticket, 0),
        'FM$999G999G990', 'NLS_NUMERIC_CHARACTERS='',.''') AS monto,
    TO_CHAR(
        CASE
            WHEN tc.monto_ticket > 100000 THEN ROUND(tc.monto_ticket * 0.07)
            WHEN tc.monto_ticket > 50000 THEN ROUND(tc.monto_ticket * 0.05)
            ELSE 0
        END,
        'FM$999G999G990', 'NLS_NUMERIC_CHARACTERS='',.''') AS bonif_x_ticket,
    TO_CHAR(
        t.sueldo_base +
        CASE
            WHEN tc.monto_ticket > 100000 THEN ROUND(tc.monto_ticket * 0.07)
            WHEN tc.monto_ticket > 50000 THEN ROUND(tc.monto_ticket * 0.05)
            ELSE 0
        END,
        'FM$999G999G990', 'NLS_NUMERIC_CHARACTERS='',.''') AS simulacion_x_ticket,
    TO_CHAR(
        ROUND(t.sueldo_base * (1 + NVL(b.porcentaje, 0))),
        'FM$999G999G990', 'NLS_NUMERIC_CHARACTERS='',.''') AS simulacion_antiguedad
FROM syn_trabajador t
INNER JOIN isapre i
    ON t.cod_isapre = i.cod_isapre
LEFT JOIN syn_tickets_concierto tc
    ON t.numrut = tc.numrut_t
-- NonEquiJoin: porcentaje según el rango de años trabajados.
LEFT JOIN syn_bono_antiguedad b
    ON TRUNC(MONTHS_BETWEEN(SYSDATE, t.fecing) / 12)
        BETWEEN b.limite_inferior AND b.limite_superior
WHERE i.porc_descto_isapre > 4
  AND TRUNC(MONTHS_BETWEEN(SYSDATE, t.fecnac) / 12) < 50
  AND NOT EXISTS (
      SELECT 1
      FROM detalle_bonificaciones_trabajador d
      WHERE d.rut = TO_CHAR(t.numrut) || '-' || UPPER(t.dvrut)
        AND d.num_ticket = NVL(TO_CHAR(tc.nro_ticket), 'No hay info')
  );

COMMIT;

-- 3. Informe ordenado por monto numérico descendente y nombre ascendente.
-- MONTO es VARCHAR2; se retira el formato monetario antes de ordenar.
SELECT
    num,
    rut,
    nombre_trabajador,
    sueldo_base,
    num_ticket,
    direccion,
    sistema_salud,
    monto,
    bonif_x_ticket,
    simulacion_x_ticket,
    simulacion_antiguedad
FROM detalle_bonificaciones_trabajador
ORDER BY TO_NUMBER(REPLACE(REPLACE(monto, '$', ''), '.', '')) DESC,
         nombre_trabajador ASC;

-- Resultado observado durante la validación: 16 filas, 12 trabajadores.
-- El resultado puede variar según la fecha de ejecución (SYSDATE).

-- ============================================================================
-- CASO 2 - Etapa 1: Vista V_AUMENTOS_ESTUDIOS
-- ============================================================================

-- 1. Segundo sinónimo privado para la vista; se reutiliza SYN_TRABAJADOR.
CREATE OR REPLACE SYNONYM syn_bono_escolar FOR bono_escolar;

-- 2. Vista de solo lectura para cajeros o trabajadores con 1 a 2 cargas.
-- Los porcentajes provienen de la tabla de parámetros BONO_ESCOLAR.
CREATE OR REPLACE VIEW v_aumentos_estudios AS
SELECT
    TO_CHAR(t.numrut,
        'FM99G999G990', 'NLS_NUMERIC_CHARACTERS='',.''') AS rut_trabajador,
    INITCAP(TRIM(t.nombre || ' ' || t.appaterno || ' ' || t.apmaterno))
        AS trabajador,
    UPPER(b.descrip) AS descrip,
    TO_CHAR(NVL(b.porc_bono, 0), 'FM00000000') AS pct_estudios,
    t.sueldo_base AS sueldo_actual,
    ROUND(t.sueldo_base * NVL(b.porc_bono, 0) / 100) AS aumento,
    TO_CHAR(
        ROUND(t.sueldo_base * (1 + NVL(b.porc_bono, 0) / 100)),
        'FM$999G999G990', 'NLS_NUMERIC_CHARACTERS='',.''') AS sueldo_aumentado
FROM syn_trabajador t
INNER JOIN syn_bono_escolar b
    ON t.id_escolaridad_t = b.id_escolar
LEFT JOIN tipo_trabajador tt
    ON t.id_categoria_t = tt.id_categoria
WHERE UPPER(tt.desc_categoria) = 'CAJERO'
   OR t.numrut IN (
       SELECT numrut_t
       FROM asignacion_familiar
       GROUP BY numrut_t
       HAVING COUNT(*) BETWEEN 1 AND 2
   )
ORDER BY b.porc_bono ASC, trabajador ASC
WITH READ ONLY;

-- 3. Verificación de la vista: 19 filas en la validación.
SELECT *
FROM v_aumentos_estudios
ORDER BY pct_estudios ASC, trabajador ASC;

-- 4. Verificación de solo lectura: READ_ONLY = Y.
SELECT view_name, read_only
FROM user_views
WHERE view_name = 'V_AUMENTOS_ESTUDIOS';

-- ============================================================================
-- CASO 2 - Etapa 2: Optimización de consultas
-- ============================================================================

-- 1. Plan original: comparación directa del apellido materno.
EXPLAIN PLAN SET STATEMENT_ID = 'S7_ANTES_BTree' FOR
SELECT numrut, fecnac, t.nombre, appaterno, t.apmaterno
FROM trabajador t
JOIN isapre i ON i.cod_isapre = t.cod_isapre
WHERE t.apmaterno = 'CASTILLO'
ORDER BY 3;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(
    'PLAN_TABLE', 'S7_ANTES_BTree', 'TYPICAL'));

-- 2. Plan original: comparación con UPPER.
EXPLAIN PLAN SET STATEMENT_ID = 'S7_ANTES_UPPER' FOR
SELECT numrut, fecnac, t.nombre, appaterno, t.apmaterno
FROM trabajador t
JOIN isapre i ON i.cod_isapre = t.cod_isapre
WHERE UPPER(t.apmaterno) = 'CASTILLO'
ORDER BY 3;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(
    'PLAN_TABLE', 'S7_ANTES_UPPER', 'TYPICAL'));

-- Ambos planes originales: TABLE ACCESS FULL sobre TRABAJADOR.
-- Costo total estimado observado: 4; plan hash: 1398254167.

-- 3. Índice B-Tree tradicional.
CREATE INDEX idx_trabajador_apm ON trabajador (apmaterno);

-- 4. Plan optimizado para la comparación directa.
EXPLAIN PLAN SET STATEMENT_ID = 'S7_DESPUES_BTREE' FOR
SELECT numrut, fecnac, t.nombre, appaterno, t.apmaterno
FROM trabajador t
JOIN isapre i ON i.cod_isapre = t.cod_isapre
WHERE t.apmaterno = 'CASTILLO'
ORDER BY 3;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(
    'PLAN_TABLE', 'S7_DESPUES_BTREE', 'TYPICAL'));

-- Resultado observado: INDEX RANGE SCAN (IDX_TRABAJADOR_APM),
-- TABLE ACCESS BY INDEX ROWID BATCHED, costo 3, plan hash 1862676152.

-- 5. Índice basado en funciones (Function Based Index).
CREATE INDEX idx_trabajador_apm_2 ON trabajador (UPPER(apmaterno));

-- 6. Plan optimizado para la comparación con UPPER.
EXPLAIN PLAN SET STATEMENT_ID = 'S7_DESPUES_UPPER' FOR
SELECT numrut, fecnac, t.nombre, appaterno, t.apmaterno
FROM trabajador t
JOIN isapre i ON i.cod_isapre = t.cod_isapre
WHERE UPPER(t.apmaterno) = 'CASTILLO'
ORDER BY 3;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(
    'PLAN_TABLE', 'S7_DESPUES_UPPER', 'TYPICAL'));

-- Resultado observado: INDEX RANGE SCAN (IDX_TRABAJADOR_APM_2),
-- TABLE ACCESS BY INDEX ROWID BATCHED, costo 3, plan hash 3175064515.
-- Se observó muestreo dinámico de estadísticas en este plan.

-- ============================================================================
-- CONCLUSIONES DE LA VALIDACIÓN EN ORACLE CLOUD
-- ============================================================================
-- Consulta                         Antes        Después
-- APMATERNO = 'CASTILLO'            FULL SCAN    INDEX RANGE SCAN
-- UPPER(APMATERNO) = 'CASTILLO'     FULL SCAN    INDEX RANGE SCAN
-- Costo total estimado (ambas)      4            3
-- Reducción del costo estimado: (4 - 3) / 4 * 100 = 25%.
-- El optimizador eligió ambos índices sin utilizar HINTS.
-- Los costos son estimaciones del optimizador, no tiempos reales.
-- Los planes pueden variar según las estadísticas y la versión de Oracle.
-- ============================================================================
-- FIN SEMANA 7
-- ============================================================================
