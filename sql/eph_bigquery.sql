--1. Tasas del mercado de trabajo por región
--    ESTADO: 1 ocupado, 2 desocupado, 3 inactivo, 4 menor de 10 años
--    Actividad  = (ocupados + desocupados) / población total
--    Empleo     = ocupados / población total
--    Desempleo  = desocupados / (ocupados + desocupados)

SELECT
    CASE REGION
        WHEN 1  THEN 'GBA'
        WHEN 40 THEN 'Noroeste'
        WHEN 41 THEN 'Noreste'
        WHEN 42 THEN 'Cuyo'
        WHEN 43 THEN 'Pampeana'
        WHEN 44 THEN 'Patagonia'
    END AS region,
    ROUND(100.0 * SUM(CASE WHEN ESTADO IN (1, 2) THEN PONDERA END) / SUM(PONDERA), 1) AS tasa_actividad,
    ROUND(100.0 * SUM(CASE WHEN ESTADO = 1 THEN PONDERA END) / SUM(PONDERA), 1)       AS tasa_empleo,
    ROUND(100.0 * SUM(CASE WHEN ESTADO = 2 THEN PONDERA END)
          / SUM(CASE WHEN ESTADO IN (1, 2) THEN PONDERA END), 1)                       AS tasa_desocupacion
FROM `eph-2t-2026.eph.individual`
GROUP BY REGION
ORDER BY tasa_desocupacion DESC;


-- ------------------------------------------------------------
-- 2. Desocupación por segmento de edad (población de 18 años y más)
-- ------------------------------------------------------------
WITH base AS (
    SELECT
        CASE
            WHEN CH06 BETWEEN 18 AND 29 THEN '18-29'
            WHEN CH06 BETWEEN 30 AND 44 THEN '30-44'
            WHEN CH06 BETWEEN 45 AND 64 THEN '45-64'
            ELSE '65+'
        END AS segmento_edad,
        ESTADO,
        PONDERA
    FROM `eph-2t-2026.eph.individual`
    WHERE CH06 >= 18 AND ESTADO IN (1, 2)
)
SELECT
    segmento_edad,
    ROUND(100.0 * SUM(CASE WHEN ESTADO = 2 THEN PONDERA END) / SUM(PONDERA), 1) AS tasa_desocupacion
FROM base
GROUP BY segmento_edad
ORDER BY segmento_edad;


-- ------------------------------------------------------------
-- 3. Ingreso medio de la ocupación principal por nivel educativo (ocupados de 18 años y más)
--    P21 = ingreso de la ocupación principal. Se excluyen ocupados sin ingreso declarado (P21 <= 0).
--    Ponderador de ingresos de la ocupación principal: PONDIIO
--    NIVEL_ED: 1 primaria incompleta ... 6 superior universitaria completa
-- ------------------------------------------------------------
WITH medias AS (
    SELECT
        NIVEL_ED,
        1.0 * SUM(P21 * PONDIIO) / SUM(PONDIIO) AS ingreso_medio
    FROM `eph-2t-2026.eph.individual`
    WHERE ESTADO = 1 AND P21 > 0 AND CH06 >= 18 AND NIVEL_ED BETWEEN 1 AND 6
    GROUP BY NIVEL_ED
)
SELECT
    CASE NIVEL_ED
        WHEN 1 THEN '1. Primaria incompleta'
        WHEN 2 THEN '2. Primaria completa'
        WHEN 3 THEN '3. Secundaria incompleta'
        WHEN 4 THEN '4. Secundaria completa'
        WHEN 5 THEN '5. Superior incompleta'
        WHEN 6 THEN '6. Superior completa'
    END AS nivel_educativo,
    ROUND(ingreso_medio) AS ingreso_medio,
    ROUND(ingreso_medio / FIRST_VALUE(ingreso_medio) OVER (ORDER BY NIVEL_ED), 2) AS veces_el_ingreso_de_primaria_incompleta
FROM medias
ORDER BY NIVEL_ED;


-- ------------------------------------------------------------
-- 4. Informalidad entre asalariados: sin descuento jubilatorio, por región
--    CAT_OCUP = 3 (obrero o empleado) , PP07H: 1 tiene descuento, 2 no tiene
-- ------------------------------------------------------------
SELECT
    CASE REGION
        WHEN 1  THEN 'GBA'
        WHEN 40 THEN 'Noroeste'
        WHEN 41 THEN 'Noreste'
        WHEN 42 THEN 'Cuyo'
        WHEN 43 THEN 'Pampeana'
        WHEN 44 THEN 'Patagonia'
    END AS region,
    ROUND(100.0 * SUM(CASE WHEN PP07H = 2 THEN PONDERA END) / SUM(PONDERA), 1) AS pct_asalariados_sin_aportes
FROM `eph-2t-2026.eph.individual`
WHERE ESTADO = 1 AND CAT_OCUP = 3 AND PP07H IN (1, 2) AND CH06 >= 18
GROUP BY REGION
ORDER BY pct_asalariados_sin_aportes DESC;


-- ------------------------------------------------------------
-- 5. Informalidad entre asalariados según nivel educativo
-- ------------------------------------------------------------
SELECT
    CASE NIVEL_ED
        WHEN 1 THEN '1. Primaria incompleta'
        WHEN 2 THEN '2. Primaria completa'
        WHEN 3 THEN '3. Secundaria incompleta'
        WHEN 4 THEN '4. Secundaria completa'
        WHEN 5 THEN '5. Superior incompleta'
        WHEN 6 THEN '6. Superior completa'
    END AS nivel_educativo,
    ROUND(100.0 * SUM(CASE WHEN PP07H = 2 THEN PONDERA END) / SUM(PONDERA), 1) AS asalariados_sin_descuento_jubilatorio
FROM `eph-2t-2026.eph.individual`
WHERE ESTADO = 1 AND CAT_OCUP = 3 AND PP07H IN (1, 2) AND CH06 >= 18 AND NIVEL_ED BETWEEN 1 AND 6
GROUP BY NIVEL_ED
ORDER BY NIVEL_ED;


-- ------------------------------------------------------------
-- 6. JOIN personas + hogares: ingreso per cápita familiar según el nivel educativo del jefe/a de hogar
--    CH03 = 1 identifica a la persona que es jefe/a de hogar.
--    Se une individual con hogar por CODUSU + NRO_HOGAR.
--    IPCF = ingreso per cápita familiar ,  PONDIH = ponderador de ingresos del hogar
--    Se excluyen hogares con ingreso no declarado (DECCFR = 12) y sin ingresos (DECCFR = 0).
-- ------------------------------------------------------------
SELECT
    CASE j.NIVEL_ED
        WHEN 1 THEN '1. Primaria incompleta'
        WHEN 2 THEN '2. Primaria completa'
        WHEN 3 THEN '3. Secundaria incompleta'
        WHEN 4 THEN '4. Secundaria completa'
        WHEN 5 THEN '5. Superior incompleta'
        WHEN 6 THEN '6. Superior completa'
    END AS nivel_educativo_jefe,
    COUNT(*)                                       AS hogares_en_muestra,
    ROUND(1.0 * SUM(h.IPCF * h.PONDIH) / SUM(h.PONDIH)) AS ipcf_medio
FROM `eph-2t-2026.eph.individual` AS j
JOIN `eph-2t-2026.eph.hogar` AS h
  ON h.CODUSU = j.CODUSU
 AND h.NRO_HOGAR = j.NRO_HOGAR
WHERE j.CH03 = 1
  AND j.NIVEL_ED BETWEEN 1 AND 6
  AND h.DECCFR BETWEEN 1 AND 10
GROUP BY j.NIVEL_ED
ORDER BY j.NIVEL_ED;


-- ------------------------------------------------------------
-- 7. Distribución de los ocupados de 18 años y más por decil de ingreso per cápita familiar
--DECCFR = decil del ingreso per cápita familiar
--    DECCFR 1 = hogares de menores ingresos, 10 = mayores ingresos
-- ------------------------------------------------------------
WITH ocupados_por_decil AS (
    SELECT DECCFR AS decil, SUM(PONDERA) AS ocupados
    FROM `eph-2t-2026.eph.individual`
    WHERE ESTADO = 1 AND CH06 >= 18 AND DECCFR BETWEEN 1 AND 10
    GROUP BY DECCFR
)
SELECT
    decil,
    ROUND(ocupados) AS ocupados,
    ROUND(100.0 * ocupados / SUM(ocupados) OVER (), 1) AS pct_del_total
FROM ocupados_por_decil
ORDER BY decil;