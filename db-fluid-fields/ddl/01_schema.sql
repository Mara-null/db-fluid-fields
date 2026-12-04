DROP SCHEMA IF EXISTS fluid CASCADE;
CREATE SCHEMA fluid;
SET search_path TO fluid, public;

SET search_path TO fluid, public;
-- ============ Справочники ============
CREATE TABLE component (
    component_id    smallserial PRIMARY KEY,
    name            varchar(50) NOT NULL UNIQUE,
    formula         varchar(20),
    is_hydrocarbon  boolean NOT NULL DEFAULT true
);
COMMENT ON TABLE  component IS 'Справочник компонентов флюида';
COMMENT ON COLUMN component.name IS 'Химическое название (methane, ethane, CO2, ...)';

CREATE TABLE unit (
    unit_id   smallserial PRIMARY KEY,
    code      varchar(10) NOT NULL UNIQUE,
    name      varchar(50) NOT NULL
);
COMMENT ON TABLE unit IS 'Единицы измерения (%, mol, kg/m3, mPa*s, MPa)';

CREATE TABLE lab (
    lab_id      serial PRIMARY KEY,
    name        varchar(200) NOT NULL UNIQUE,
    city        varchar(100) NOT NULL,
    accreditation varchar(50)
);
COMMENT ON TABLE lab IS 'Лаборатории, выполняющие анализы проб';

CREATE TABLE field (
    field_id   serial PRIMARY KEY,
    name       varchar(200) NOT NULL UNIQUE,
    region     varchar(100) NOT NULL,
    start_year smallint CHECK (start_year BETWEEN 1900 AND 2100)
);
COMMENT ON TABLE field IS 'Месторождения';

CREATE TABLE reservoir (
    reservoir_id serial PRIMARY KEY,
    field_id     int NOT NULL REFERENCES field(field_id) ON DELETE CASCADE,
    name         varchar(100) NOT NULL,
    age_period   varchar(50),
    UNIQUE (field_id, name)
);
COMMENT ON TABLE reservoir IS 'Пласты/горизонты в рамках месторождения';

CREATE TABLE well (
    well_id     serial PRIMARY KEY,
    field_id    int NOT NULL REFERENCES field(field_id) ON DELETE CASCADE,
    well_number varchar(50) NOT NULL,
    well_type   varchar(20) NOT NULL DEFAULT 'production'
                CHECK (well_type IN ('production','injection','exploration','observation')),
    UNIQUE (field_id, well_number)
);
COMMENT ON TABLE well IS 'Скважины';

-- ============ Факты ============
CREATE TABLE fluid_sample (
    sample_id    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    well_id      int NOT NULL REFERENCES well(well_id) ON DELETE CASCADE,
    reservoir_id int NOT NULL REFERENCES reservoir(reservoir_id),
    sample_date  timestamptz NOT NULL,
    depth_m      numeric(8,2) CHECK (depth_m > 0),
    fluid_type   varchar(20) NOT NULL
                 CHECK (fluid_type IN ('oil','gas','condensate','water'))
);
COMMENT ON TABLE fluid_sample IS 'Пробы флюида, отобранные из скважин';

CREATE TABLE lab_analysis (
    analysis_id  bigserial PRIMARY KEY,
    sample_id    uuid NOT NULL REFERENCES fluid_sample(sample_id) ON DELETE CASCADE,
    lab_id       int NOT NULL REFERENCES lab(lab_id),
    analysis_date timestamptz NOT NULL,
    density_kg_m3        numeric(10,3) CHECK (density_kg_m3 > 0),
    viscosity_cp         numeric(12,4) CHECK (viscosity_cp >= 0),
    saturation_pressure_mpa numeric(10,3) CHECK (saturation_pressure_mpa >= 0),
    gas_content_m3_m3    numeric(10,3) CHECK (gas_content_m3_m3 >= 0),
    extra_props          jsonb
);
COMMENT ON TABLE lab_analysis IS 'Результаты лабораторных анализов проб';

CREATE TABLE sample_component (
    sample_id    uuid NOT NULL REFERENCES fluid_sample(sample_id) ON DELETE CASCADE,
    component_id smallint NOT NULL REFERENCES component(component_id),
    mol_fraction numeric(8,6) NOT NULL CHECK (mol_fraction BETWEEN 0 AND 1),
    PRIMARY KEY (sample_id, component_id)
);
COMMENT ON TABLE sample_component IS 'Компонентный состав пробы (мольные доли)';