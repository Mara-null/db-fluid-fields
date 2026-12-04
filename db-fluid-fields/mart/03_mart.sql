-- === ЧАСТЬ 1: УДАЛЕНИЕ И СОЗДАНИЕ СХЕМЫ ВИТРИНЫ ===
DROP SCHEMA IF EXISTS fluid_mart CASCADE;
CREATE SCHEMA fluid_mart;
SET search_path TO fluid_mart, fluid, public;

-- === ЧАСТЬ 2: СОЗДАНИЕ ИЗМЕРЕНИЙ ===
CREATE TABLE dim_well (
  well_key   serial PRIMARY KEY,
  well_id    int NOT NULL,
  field_name varchar(200) NOT NULL,
  region     varchar(100) NOT NULL,
  reservoir  varchar(100) NOT NULL
);

CREATE TABLE dim_component (
  component_key serial PRIMARY KEY,
  component_id  smallint NOT NULL,
  name          varchar(50) NOT NULL
);

CREATE TABLE dim_lab (
  lab_key     serial PRIMARY KEY,
  lab_id      int NOT NULL,
  name        varchar(200) NOT NULL,
  city        varchar(100) NOT NULL,
  valid_from  timestamptz NOT NULL,
  valid_to    timestamptz,
  is_current  boolean NOT NULL DEFAULT true,
  version     int NOT NULL DEFAULT 1
);

-- === ЧАСТЬ 3: СОЗДАНИЕ ТАБЛИЦЫ ФАКТОВ ===
CREATE TABLE fact_fluid_analysis (
  analysis_id            bigint NOT NULL,
  component_key          int NOT NULL REFERENCES dim_component(component_key),
  sample_id              uuid NOT NULL,
  well_key               int NOT NULL REFERENCES dim_well(well_key),
  lab_key                int NOT NULL REFERENCES dim_lab(lab_key),
  analysis_date          timestamptz NOT NULL,
  density_kg_m3          numeric(10,3),
  viscosity_cp           numeric(12,4),
  saturation_pressure_mpa numeric(10,3),
  gas_content_m3_m3      numeric(10,3),
  mol_fraction           numeric(8,6),
  PRIMARY KEY (analysis_id, component_key)
);

-- === ЧАСТЬ 4: ЗАГРУЗКА ДАННЫХ ===
INSERT INTO dim_well(well_id, field_name, region, reservoir)
SELECT w.well_id, f.name, f.region, r.name
FROM fluid.well w
JOIN fluid.field f ON f.field_id = w.field_id
JOIN fluid.reservoir r ON r.field_id = w.field_id
JOIN (SELECT DISTINCT well_id FROM fluid.fluid_sample) s ON s.well_id = w.well_id;

INSERT INTO dim_component(component_id, name)
SELECT component_id, name FROM fluid.component;

INSERT INTO dim_lab(lab_id, name, city, valid_from, is_current)
SELECT lab_id, name, city, now(), true FROM fluid.lab;

INSERT INTO fact_fluid_analysis (analysis_id, component_key, sample_id, well_key, lab_key, analysis_date, density_kg_m3, viscosity_cp, saturation_pressure_mpa, gas_content_m3_m3, mol_fraction)
SELECT 
    la.analysis_id, 
    dc.component_key, 
    s.sample_id,
    MAX(dw.well_key) AS well_key,
    MAX(dl.lab_key) AS lab_key,
    MAX(la.analysis_date) AS analysis_date,
    MAX(la.density_kg_m3) AS density_kg_m3,
    MAX(la.viscosity_cp) AS viscosity_cp,
    MAX(la.saturation_pressure_mpa) AS saturation_pressure_mpa,
    MAX(la.gas_content_m3_m3) AS gas_content_m3_m3,
    MAX(sc.mol_fraction) AS mol_fraction
FROM fluid.lab_analysis la
JOIN fluid.fluid_sample s ON s.sample_id = la.sample_id
JOIN fluid_mart.dim_well dw ON dw.well_id = s.well_id
JOIN fluid_mart.dim_lab dl  ON dl.lab_id = la.lab_id AND dl.is_current
JOIN fluid.sample_component sc ON sc.sample_id = s.sample_id
JOIN fluid_mart.dim_component dc ON dc.component_id = sc.component_id
GROUP BY la.analysis_id, dc.component_key, s.sample_id;

-- === ЧАСТЬ 5: ПРОВЕРКА ===
SELECT 'fact_fluid_analysis' AS tbl, count(*) FROM fact_fluid_analysis;