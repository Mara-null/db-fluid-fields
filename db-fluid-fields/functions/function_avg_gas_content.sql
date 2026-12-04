SET search_path TO fluid, public;

CREATE OR REPLACE FUNCTION avg_gas_content(p_well_id int)
RETURNS numeric
LANGUAGE plpgsql AS $$
DECLARE
  v_total numeric;
  v_cnt   int;
BEGIN
  SELECT sum(la.gas_content_m3_m3), count(*)
    INTO v_total, v_cnt
  FROM lab_analysis la
  JOIN fluid_sample s ON s.sample_id = la.sample_id
  WHERE s.well_id = p_well_id
    AND la.gas_content_m3_m3 IS NOT NULL;

  IF v_cnt = 0 OR v_total IS NULL THEN
    RETURN NULL;                 -- граничный случай: нет данных
  END IF;

  RETURN round(v_total / v_cnt, 3);
END;
$$;