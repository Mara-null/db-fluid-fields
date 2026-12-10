-- Создаем схему для эксперимента
CREATE SCHEMA IF NOT EXISTS bad_example;
SET search_path TO bad_example;

-- СОЗДАЕМ ПЛОХУЮ ТАБЛИЦУ (Антипаттерн)
CREATE TABLE sample_flat (
    sample_id INT,
    field_name VARCHAR(100),
    well_name VARCHAR(50),
    sample_date DATE,
    lab_name VARCHAR(100),
    component_name_1 VARCHAR(50),
    mol_frac_1 NUMERIC,
    component_name_2 VARCHAR(50),
    mol_frac_2 NUMERIC
);

-- Вставляем данные (все в куче)
INSERT INTO sample_flat VALUES 
(1, 'Приобское', 'W-1', '2023-01-01', 'ТюменьНИИ', 'methane', 0.8, 'ethane', 0.2),
(2, 'Приобское', 'W-1', '2023-02-01', 'ТюменьНИИ', 'methane', 0.7, 'ethane', 0.3),
(3, 'Приобское', 'W-2', '2023-01-01', 'ВНИИ', 'methane', 0.9, 'ethane', 0.1);

-- ШАГ 1: Убираем повторяющиеся группы
CREATE TABLE sample_1nf (
    sample_id INT,
    field_name VARCHAR(100),
    well_name VARCHAR(50),
    sample_date DATE,
    lab_name VARCHAR(100),
    component_name VARCHAR(50),
    mol_frac NUMERIC
);

-- Переносим данные, размножив строки для каждого компонента
INSERT INTO sample_1nf VALUES 
(1, 'Приобское', 'W-1', '2023-01-01', 'ТюменьНИИ', 'methane', 0.8),
(1, 'Приобское', 'W-1', '2023-01-01', 'ТюменьНИИ', 'ethane', 0.2),
(2, 'Приобское', 'W-1', '2023-02-01', 'ТюменьНИИ', 'methane', 0.7),
(2, 'Приобское', 'W-1', '2023-02-01', 'ТюменьНИИ', 'ethane', 0.3),
(3, 'Приобское', 'W-2', '2023-01-01', 'ВНИИ', 'methane', 0.9),
(3, 'Приобское', 'W-2', '2023-01-01', 'ВНИИ', 'ethane', 0.1);

-- ШАГ 2: Убираем частичные зависимости от составного ключа
-- Создаем таблицу для информации о пробе
CREATE TABLE sample_2nf (
    sample_id INT PRIMARY KEY,
    field_name VARCHAR(100),
    well_name VARCHAR(50),
    sample_date DATE,
    lab_name VARCHAR(100)
);

-- Создаем таблицу для состава пробы
CREATE TABLE sample_component_2nf (
    sample_id INT,
    component_name VARCHAR(50),
    mol_frac NUMERIC,
    PRIMARY KEY (sample_id, component_name)
);

-- Переносим данные
INSERT INTO sample_2nf VALUES 
(1, 'Приобское', 'W-1', '2023-01-01', 'ТюменьНИИ'),
(2, 'Приобское', 'W-1', '2023-02-01', 'ТюменьНИИ'),
(3, 'Приобское', 'W-2', '2023-01-01', 'ВНИИ');

INSERT INTO sample_component_2nf VALUES 
(1, 'methane', 0.8), (1, 'ethane', 0.2),
(2, 'methane', 0.7), (2, 'ethane', 0.3),
(3, 'methane', 0.9), (3, 'ethane', 0.1);

-- ШАГ 3: Убираем транзитивные зависимости
-- Создаем справочники
CREATE TABLE field (
    field_id SERIAL PRIMARY KEY,
    field_name VARCHAR(100) UNIQUE
);

CREATE TABLE well (
    well_id SERIAL PRIMARY KEY,
    field_id INT REFERENCES field(field_id),
    well_name VARCHAR(50) UNIQUE
);

CREATE TABLE lab (
    lab_id SERIAL PRIMARY KEY,
    lab_name VARCHAR(100) UNIQUE
);

CREATE TABLE component (
    component_id SERIAL PRIMARY KEY,
    component_name VARCHAR(50) UNIQUE
);

-- Создаем таблицы фактов
CREATE TABLE fluid_sample (
    sample_id INT PRIMARY KEY,
    well_id INT REFERENCES well(well_id),
    lab_id INT REFERENCES lab(lab_id),
    sample_date DATE
);

CREATE TABLE sample_component (
    sample_id INT REFERENCES fluid_sample(sample_id),
    component_id INT REFERENCES component(component_id),
    mol_frac NUMERIC,
    PRIMARY KEY (sample_id, component_id)
);