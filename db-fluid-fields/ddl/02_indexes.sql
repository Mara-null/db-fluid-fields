-- Убедимся, что мы работаем в правильной схеме
SET search_path TO fluid, public;

-- 1. B-tree (для фильтрации по датам)
CREATE INDEX IF NOT EXISTS idx_sample_date ON fluid_sample(sample_date);

-- 2. Составной частичный (для поиска по sample_id и плотности)
CREATE INDEX IF NOT EXISTS idx_analysis_sample_density 
  ON lab_analysis(sample_id, density_kg_m3) 
  WHERE density_kg_m3 IS NOT NULL;

-- 3. GIN (для поиска внутри JSONB-поля extra_props)
CREATE INDEX IF NOT EXISTS idx_analysis_extra_gin 
  ON lab_analysis USING gin (extra_props);

-- Обновляем статистику для планировщика запросов
ANALYZE fluid_sample;
ANALYZE lab_analysis;