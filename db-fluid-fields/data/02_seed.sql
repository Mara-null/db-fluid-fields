-- === ЧАСТЬ 3: ГЕНЕРАЦИЯ ДАННЫХ ===
INSERT INTO component(name, formula, is_hydrocarbon) VALUES
 ('methane','CH4',true),('ethane','C2H6',true),('propane','C3H8',true),
 ('butane','C4H10',true),('pentane','C5H12',true),('hexane_plus','C6+',true),
 ('nitrogen','N2',false),('carbon_dioxide','CO2',false),
 ('hydrogen_sulfide','H2S',false),('water','H2O',false);

INSERT INTO unit(code,name) VALUES
 ('mol','мольная доля'),('%','процент'),('kg_m3','кг/м3'),
 ('mPa_s','мПа*с'),('MPa','МПа'),('m3_m3','м3/м3');

INSERT INTO lab(name,city,accreditation) VALUES
 ('ТюменьНИИгипрогаз','Тюмень','ISO/IEC 17025'),
 ('ВНИИнефть','Москва','ISO/IEC 17025'),
 ('СургутНИПИнефть','Сургут','ISO/IEC 17025'),
 ('БашНИПИнефть','Уфа','ISO/IEC 17025'),
 ('ПермНИПИнефть','Пермь','ISO/IEC 17025');

INSERT INTO field(name,region,start_year) VALUES
 ('Приобское','ХМАО',1982),('Самотлорское','ХМАО',1965),
 ('Ромашкинское','Татарстан',1948),('Западная Сибирь-1','ЯНАО',1990),
 ('Астраханское','Астраханская обл.',1971),
 ('Оренбургское','Оренбургская обл.',1968);

INSERT INTO reservoir(field_id, name, age_period)
SELECT f.field_id, x.r, x.a
FROM field f
CROSS JOIN (VALUES ('Пласт А','Юрский'),('Пласт Б','Меловой'),('Пласт В','Девонский')) AS x(r,a);

INSERT INTO well(field_id, well_number, well_type)
SELECT f.field_id,
       (g || '-' || n)::text,
       CASE WHEN n % 17 = 0 THEN 'exploration'
            WHEN n % 11 = 0 THEN 'injection'
            ELSE 'production' END
FROM field f
CROSS JOIN generate_series(1,40) n
CROSS JOIN (VALUES ('W')) AS w(g);

INSERT INTO fluid_sample(sample_id, well_id, reservoir_id, sample_date, depth_m, fluid_type)
SELECT gen_random_uuid(),
       w.well_id,
       (SELECT reservoir_id FROM reservoir r
         WHERE r.field_id = w.field_id
         ORDER BY random() LIMIT 1),
       timestamptz '2022-01-01' + (random()*1000)::int * interval '1 day',
       1500 + random()*2500,
       (ARRAY['oil','oil','oil','gas','gas','condensate','water'])[1 + floor(random()*7)::int]
FROM well w
CROSS JOIN generate_series(1,30);

INSERT INTO lab_analysis(sample_id, lab_id, analysis_date,
                         density_kg_m3, viscosity_cp,
                         saturation_pressure_mpa, gas_content_m3_m3, extra_props)
SELECT s.sample_id,
       (SELECT lab_id FROM lab ORDER BY random() LIMIT 1),
       s.sample_date + (random()*30)::int * interval '1 day',
       CASE s.fluid_type
            WHEN 'oil'        THEN 780 + random()*150
            WHEN 'gas'        THEN 0.7 + random()*0.5
            WHEN 'condensate' THEN 720 + random()*80
            ELSE 1000 + random()*50 END,
       CASE s.fluid_type
            WHEN 'oil'  THEN 0.5 + random()*20
            WHEN 'gas'  THEN 0.01 + random()*0.05
            ELSE 0.9 + random()*0.2 END,
       CASE s.fluid_type WHEN 'oil' THEN 8 + random()*20 ELSE NULL END,
       CASE s.fluid_type WHEN 'oil' THEN 50 + random()*200 ELSE NULL END,
       jsonb_build_object('temp_C', 60 + (random()*40)::int,
                          'pressure_MPa', 15 + (random()*20)::int)
FROM fluid_sample s
WHERE random() < 0.85;

WITH picks AS (
  SELECT s.sample_id,
         c.component_id,
         random() AS w,
         row_number() OVER (PARTITION BY s.sample_id ORDER BY random()) AS rn
  FROM fluid_sample s
  CROSS JOIN component c
), filtered AS (
  SELECT sample_id, component_id, w
  FROM picks WHERE rn <= 5
), norm AS (
  SELECT sample_id, component_id,
         w / sum(w) OVER (PARTITION BY sample_id) AS frac
  FROM filtered
)
INSERT INTO sample_component(sample_id, component_id, mol_fraction)
SELECT sample_id, component_id, round(frac::numeric, 6)
FROM norm;

-- === ЧАСТЬ 4: ПРОВЕРКА ===
SELECT 'fluid_sample' AS tbl, count(*) FROM fluid_sample
UNION ALL SELECT 'lab_analysis', count(*) FROM lab_analysis
UNION ALL SELECT 'sample_component', count(*) FROM sample_component;