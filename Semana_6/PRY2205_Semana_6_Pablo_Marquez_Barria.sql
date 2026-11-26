-- ============================================================
-- DUOC UC - Consulta de Bases de Datos (PRY2205)
-- Semana 6 - Evaluación Sumativa - Forma B
-- BANK OF BONK
-- Esquema: PRY2205_S6
-- ============================================================
-- Requisito previo: esquema creado y poblado.
-- Ejecutar los tres casos en orden, como script SQL.
-- Caso 1: ingresar el mínimo de transacciones cuando se solicite.
-- Caso 2: se reconstruye la tabla de resumen para evitar duplicados.
-- Caso 3: se actualizan los puntos de los clientes beneficiarios.
-- Los períodos se determinan a partir de SYSDATE.
-- ============================================================

-- ============================================================
-- CASO 1: REPORTERÍA DE CLIENTES
-- ============================================================

SELECT
    -- Primer nombre y apellidos, en formato título.
    INITCAP(TRIM(c.pnombre || ' ' ||
                 c.appaterno || ' ' ||
                 c.apmaterno)) AS "Nombre Cliente",

    -- RUT con separador de miles y DV en mayúscula.
    TO_CHAR(c.numrun, 'FM99G999G990',
        'NLS_NUMERIC_CHARACTERS='',.''')
        || '-' || UPPER(c.dvrun) AS "RUT Cliente",

    TO_CHAR(c.fecha_inscripcion, 'MON-YYYY',
        'NLS_DATE_LANGUAGE=SPANISH') AS "Fecha Inscripción",

    -- Clasificación geográfica según la región de residencia.
    CASE
        WHEN c.cod_region IN (1, 2, 3, 4, 15)
            THEN 'Zona Norte'
        WHEN c.cod_region IN (5, 6, 7, 8, 13, 16)
            THEN 'Zona Centro'
        WHEN c.cod_region IN (9, 10, 11, 12, 14)
            THEN 'Zona Sur'
        ELSE 'Sin Clasificar'
    END AS "Zona cliente",

    tc.nombre_tipo_cliente AS "Tipo cliente",
    COUNT(*) AS "Transacciones",
    t.nro_tarjeta AS "Número tarjeta",

    TO_CHAR(t.cupo_compra, 'FM$999G999G990',
        'NLS_NUMERIC_CHARACTERS='',.''') AS "Cupo compra",

    TO_CHAR(t.cupo_disp_compra, 'FM$999G999G990',
        'NLS_NUMERIC_CHARACTERS='',.''') AS "Cupo disponible",

    -- Porcentaje entero, controlando la división por cero.
    NVL(ROUND(t.cupo_disp_compra /
        NULLIF(t.cupo_compra, 0) * 100), 0) AS "Disponibilidad %"

FROM cliente c
INNER JOIN tipo_cliente tc
    ON c.cod_tipo_cliente = tc.cod_tipo_cliente
INNER JOIN tarjeta_cliente t
    ON c.numrun = t.numrun
INNER JOIN transaccion_tarjeta_cliente tr
    ON t.nro_tarjeta = tr.nro_tarjeta

-- Año calendario inmediatamente anterior.
WHERE tr.fecha_transaccion >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -12)
  AND tr.fecha_transaccion < TRUNC(SYSDATE, 'YYYY')
  AND t.nro_tarjeta IN (

    -- Tarjetas que cumplen el mínimo solicitado al usuario.
    SELECT nro_tarjeta
    FROM transaccion_tarjeta_cliente
    WHERE fecha_transaccion >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -12)
      AND fecha_transaccion < TRUNC(SYSDATE, 'YYYY')
    GROUP BY nro_tarjeta
    HAVING COUNT(*) >= &min_transacciones

    INTERSECT

    -- Tarjetas con al menos un avance o súper avance en efectivo.
    SELECT nro_tarjeta
    FROM transaccion_tarjeta_cliente
    WHERE fecha_transaccion >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -12)
      AND fecha_transaccion < TRUNC(SYSDATE, 'YYYY')
      AND cod_tptran_tarjeta IN (102, 103)
)
GROUP BY
    c.numrun,
    c.dvrun,
    c.pnombre,
    c.appaterno,
    c.apmaterno,
    c.fecha_inscripcion,
    c.cod_region,
    tc.nombre_tipo_cliente,
    t.nro_tarjeta,
    t.cupo_compra,
    t.cupo_disp_compra
ORDER BY
    "Transacciones" DESC,
    "Zona cliente" ASC,
    "Nombre Cliente" ASC;

-- FIN CASO 1


-- ============================================================
-- CASO 2: RESUMEN DE COMPRA
-- ============================================================

-- El resumen anual se genera nuevamente en cada ejecución.
-- Se eliminan solo los registros de la tabla de resumen, no los
-- datos originales de clientes, tarjetas ni transacciones.
-- No confirmar el DELETE por separado: forma parte de la recarga.
DELETE FROM resumen_compra_avance_puntos;

INSERT INTO resumen_compra_avance_puntos (
    run_cliente,
    nombre_cliente,
    monto_compras_avances,
    categorizacion_cliente,
    puntos
)
SELECT
    -- RUN con separador de miles y DV en minúscula.
    TO_CHAR(c.numrun, 'FM00G000G000',
        'NLS_NUMERIC_CHARACTERS='',.''')
        || '-' || LOWER(c.dvrun) AS RUN_CLIENTE,

    -- Nombre completo en formato título, sin espacios redundantes.
    INITCAP(TRIM(
        REGEXP_REPLACE(
            c.pnombre || ' ' ||
            c.snombre || ' ' ||
            c.appaterno || ' ' ||
            c.apmaterno, ' +', ' '
        )
    )) AS NOMBRE_CLIENTE,

    -- Monto acumulado de todas las tarjetas del cliente.
    TO_CHAR(
        NVL(SUM(tr.monto_total_transaccion), 0),
        'FM$999G999G990',
        'NLS_NUMERIC_CHARACTERS='',.'''
    ) AS MONTO_COMPRAS_AVANCES,

    -- Categoría determinada por el monto acumulado.
    CASE
        WHEN NVL(SUM(tr.monto_total_transaccion), 0) < 100000
            THEN 'SIN CATEGORIA'
        WHEN SUM(tr.monto_total_transaccion) <= 1000000
            THEN 'BRONCE'
        WHEN SUM(tr.monto_total_transaccion) <= 4000000
            THEN 'PLATA'
        WHEN SUM(tr.monto_total_transaccion) <= 8000000
            THEN 'SILVER'
        WHEN SUM(tr.monto_total_transaccion) <= 15000000
            THEN 'GOLD'
        ELSE 'PLATINUM'
    END AS CATEGORIZACION_CLIENTE,

    0 AS PUNTOS

FROM cliente c

-- Solo clientes que poseen al menos una tarjeta BCARD.
INNER JOIN tarjeta_cliente t
    ON c.numrun = t.numrun

-- LEFT JOIN conserva los clientes sin transacciones en el período.
LEFT JOIN transaccion_tarjeta_cliente tr
    ON t.nro_tarjeta = tr.nro_tarjeta
    AND tr.fecha_transaccion >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -12)
    AND tr.fecha_transaccion < TRUNC(SYSDATE, 'YYYY')

-- Diez años calendario anteriores, excluyendo el año actual.
WHERE c.fecha_inscripcion >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -120)
  AND c.fecha_inscripcion < TRUNC(SYSDATE, 'YYYY')

GROUP BY
    c.numrun,
    c.dvrun,
    c.pnombre,
    c.snombre,
    c.appaterno,
    c.apmaterno;

COMMIT;

-- Verificación del resumen con los puntos inicializados en cero.
SELECT
    run_cliente,
    nombre_cliente,
    monto_compras_avances,
    categorizacion_cliente,
    puntos
FROM resumen_compra_avance_puntos
ORDER BY nombre_cliente ASC;

-- FIN CASO 2


-- ============================================================
-- CASO 3: CÁLCULO DE PUNTOS
-- ============================================================

UPDATE resumen_compra_avance_puntos r

-- Subconsulta correlacionada: calcula los puntos a partir de todas
-- las transacciones del cliente durante el año calendario anterior.
-- Se asignan 250 puntos por cada $10.000 de manera proporcional.
SET puntos = NVL((
    SELECT
        ROUND(
            NVL(SUM(tr.monto_total_transaccion), 0)
            / 10000 * 250
        )
    FROM cliente c
    INNER JOIN tarjeta_cliente t
        ON c.numrun = t.numrun
    INNER JOIN transaccion_tarjeta_cliente tr
        ON t.nro_tarjeta = tr.nro_tarjeta
    WHERE r.run_cliente =
        TO_CHAR(c.numrun, 'FM00G000G000',
            'NLS_NUMERIC_CHARACTERS='',.''')
        || '-' || LOWER(c.dvrun)
      AND tr.fecha_transaccion >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -12)
      AND tr.fecha_transaccion < TRUNC(SYSDATE, 'YYYY')
    GROUP BY c.numrun
), 0)

-- Solo clientes con categoría y al menos una tarjeta con cupo
-- de compra igual o superior a $1.000.000.
WHERE r.categorizacion_cliente <> 'SIN CATEGORIA'
  AND EXISTS (
    SELECT 1
    FROM cliente c
    INNER JOIN tarjeta_cliente t
        ON c.numrun = t.numrun
    WHERE r.run_cliente =
        TO_CHAR(c.numrun, 'FM00G000G000',
            'NLS_NUMERIC_CHARACTERS='',.''')
        || '-' || LOWER(c.dvrun)
      AND t.cupo_compra >= 1000000
);

COMMIT;

-- Verificación final: beneficiarios con puntos y no beneficiarios
-- conservando los cero puntos inicializados en el Caso 2.
SELECT
    run_cliente,
    nombre_cliente,
    monto_compras_avances,
    categorizacion_cliente,
    puntos
FROM resumen_compra_avance_puntos
ORDER BY nombre_cliente ASC;

-- ============================================================
-- FIN CASO 3 - FIN DE LA EVALUACIÓN
-- ============================================================
