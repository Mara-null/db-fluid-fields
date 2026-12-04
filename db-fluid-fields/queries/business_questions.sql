SET search_path TO fluid, public;

-- (1) Средний компонентный состав по месторождению за период
SELECT f.name AS field_name, c.name AS component, round(avg(sc.mol_fraction),4) AS avg_frac
FROM sample_component sc
JOIN fluid_sample s ON s.sample_id = sc.sample_id
JOIN well w         ON w.well_id = s.well_id
JOIN field f        ON f.field_id = w.field_id
JOIN component c    ON c.component_id = sc.component_id
WHERE s.sample_date BETWEEN '2022-01-01' AND '2024-12-31'
GROUP BY f.name, c.name
ORDER BY f.name, avg_frac DESC;

-- (2) Скважины с аномальным газосодержанием (коррелированный подзапрос)
SELECT w.well_id, w.well_number, round(avg(la.gas_content_m3_m3), 2) AS avg_gc
FROM well w
JOIN fluid_sample s  ON s.well_id = w.well_id
JOIN lab_analysis la ON la.sample_id = s.sample_id
WHERE la.gas_content_m3_m3 IS NOT NULL
GROUP BY w.well_id, w.well_number
HAVING avg(la.gas_content_m3_m3) >
       (SELECT avg(la2.gas_content_m3_m3) * 1.2  -- Снизили порог с 1.5 до 1.2
        FROM fluid_sample s2
        JOIN lab_analysis la2 ON la2.sample_id = s2.sample_id
        WHERE s2.well_id IN (SELECT well_id FROM well w2 WHERE w2.field_id = w.field_id)
          AND la2.gas_content_m3_m3 IS NOT NULL)
ORDER BY avg_gc DESC;

-- (3) Динамика плотности/вязкости по месяцам (CTE)
WITH monthly AS (
  SELECT date_trunc('month', la.analysis_date) AS mon,
         avg(la.density_kg_m3)  AS avg_density,
         avg(la.viscosity_cp)   AS avg_visc
  FROM lab_analysis la
  JOIN fluid_sample s ON s.sample_id = la.sample_id
  JOIN well w ON w.well_id = s.well_id
  JOIN field f ON f.field_id = w.field_id
  WHERE f.name = 'Приобское'
  GROUP BY 1
)
SELECT * FROM monthly ORDER BY mon;

-- (4) Пробы без полного набора анализов (LEFT JOIN + IS NULL)
SELECT s.sample_id, s.sample_date, s.fluid_type
FROM fluid_sample s
LEFT JOIN lab_analysis la ON la.sample_id = s.sample_id
WHERE la.analysis_id IS NULL
ORDER BY s.sample_date DESC
LIMIT 100;

-- (5) Рейтинг лабораторий (оконная функция)
SELECT lab_name, cnt, avg_days,
       rank() OVER (ORDER BY cnt DESC) AS rnk
FROM (
  SELECT l.name AS lab_name,
         count(*) AS cnt,
         round(avg(extract(epoch FROM la.analysis_date - s.sample_date)/86400),1) AS avg_days
  FROM lab_analysis la
  JOIN lab l ON l.lab_id = la.lab_id
  JOIN fluid_sample s ON s.sample_id = la.sample_id
  GROUP BY l.name
) t
ORDER BY rnk;