-- === ФУНКЦИЯ ДЛЯ РЕАЛИЗАЦИИ SCD-2 (ИСТОРИЧНОСТИ) ===
-- Эта функция автоматически закрывает старую версию лаборатории,
-- если изменились её атрибуты (название или город), и создает новую.

CREATE OR REPLACE FUNCTION fluid_mart.lab_scd2_upsert(
    p_lab_id int, 
    p_new_name varchar, 
    p_new_city varchar
)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  -- 1. Закрываем текущую (старую) версию, если данные изменились
  UPDATE fluid_mart.dim_lab
     SET valid_to = now(), 
         is_current = false
   WHERE lab_id = p_lab_id
     AND is_current = true
     AND (name <> p_new_name OR city <> p_new_city);

  -- 2. Открываем новую версию, если предыдущая была закрыта (или записи вообще нет)
  INSERT INTO fluid_mart.dim_lab(lab_id, name, city, valid_from, is_current, version)
  SELECT p_lab_id, p_new_name, p_new_city, now(), true,
         COALESCE((SELECT max(version) FROM fluid_mart.dim_lab WHERE lab_id = p_lab_id), 0) + 1
  WHERE NOT EXISTS (
    SELECT 1 FROM fluid_mart.dim_lab
     WHERE lab_id = p_lab_id AND is_current = true
  );
END; $$;


-- === ТЕСТИРОВАНИЕ SCD-2 ===

-- 1. Вызываем функцию, чтобы изменить город у лаборатории с ID = 1
SELECT fluid_mart.lab_scd2_upsert(1, 'ТюменьНИИгипрогаз', 'Тюмень-Новый');

-- 2. Проверяем результат
-- Должно появиться ДВЕ строки для lab_id = 1:
-- - Старая версия: is_current = false, valid_to заполнено, version = 1
-- - Новая версия:  is_current = true,  valid_to = NULL,    version = 2
SELECT * FROM fluid_mart.dim_lab WHERE lab_id = 1;