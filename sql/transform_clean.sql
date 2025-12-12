-- transform_clean.sql
-- This script performs cleaning of raw_water_data and saves results into clean_water_data
-- It avoids modifying raw data and writes sanitized rows to clean_water_data

BEGIN;

-- 1. Create temp cleaned table with invalid values set to NULL
DROP TABLE IF EXISTS tmp_cleaning;
CREATE TEMP TABLE tmp_cleaning AS
SELECT
    id,
    station_id,
    timestamp,
    latitude,
    longitude,
    CASE WHEN ph < 4.0 OR ph > 10.0 OR ph = -999.0 THEN NULL ELSE ph END AS ph,
    CASE WHEN dissolved_oxygen < 0.0 OR dissolved_oxygen > 20.0 OR dissolved_oxygen = -999.0 THEN NULL ELSE dissolved_oxygen END AS dissolved_oxygen,
    CASE WHEN turbidity < 0.0 OR turbidity > 200.0 OR turbidity = -999.0 THEN NULL ELSE turbidity END AS turbidity,
    CASE WHEN temperature < 0.0 OR temperature > 40.0 OR temperature = -999.0 THEN NULL ELSE temperature END AS temperature,
    CASE WHEN conductivity < 0.0 OR conductivity > 3000.0 OR conductivity = -999.0 THEN NULL ELSE conductivity END AS conductivity,
    CASE WHEN nitrate < 0.0 OR nitrate > 50.0 OR nitrate = -999.0 THEN NULL ELSE nitrate END AS nitrate,
    CASE WHEN phosphate < 0.0 OR phosphate > 5.0 OR phosphate = -999.0 THEN NULL ELSE phosphate END AS phosphate,
    CASE WHEN heavy_metals < 0.0 OR heavy_metals > 1.0 OR heavy_metals = -999.0 THEN NULL ELSE heavy_metals END AS heavy_metals,
    battery_level,
    signal_strength,
    loaded_at,
    file_source
FROM raw_water_data;

-- 2. Fill missing values with station medians (fallback)
-- We'll compute station medians using percentile_cont
DROP TABLE IF EXISTS tmp_station_median;
CREATE TEMP TABLE tmp_station_median AS
SELECT
  station_id,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY ph) AS median_ph,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY dissolved_oxygen) AS median_do,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY turbidity) AS median_turbidity,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY temperature) AS median_temperature,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY conductivity) AS median_conductivity,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY nitrate) AS median_nitrate,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY phosphate) AS median_phosphate,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY heavy_metals) AS median_metals
FROM tmp_cleaning
GROUP BY station_id;

-- 3. Calculate scores and WQI
DROP TABLE IF EXISTS tmp_wqi;
CREATE TEMP TABLE tmp_wqi AS
SELECT
  c.id,
  c.station_id,
  c.timestamp,
  COALESCE(c.latitude, NULL) as latitude,
  COALESCE(c.longitude, NULL) as longitude,
  COALESCE(c.ph, s.median_ph) as ph,
  COALESCE(c.dissolved_oxygen, s.median_do) as dissolved_oxygen,
  COALESCE(c.turbidity, s.median_turbidity) as turbidity,
  COALESCE(c.temperature, s.median_temperature) as temperature,
  COALESCE(c.conductivity, s.median_conductivity) as conductivity,
  COALESCE(c.nitrate, s.median_nitrate) as nitrate,
  COALESCE(c.phosphate, s.median_phosphate) as phosphate,
  COALESCE(c.heavy_metals, s.median_metals) as heavy_metals,
  c.battery_level,
  c.signal_strength,
  c.loaded_at,
  c.file_source
FROM tmp_cleaning c
LEFT JOIN tmp_station_median s ON c.station_id = s.station_id;

-- Simple score functions used to compute WQI (simplified)
-- We'll compute placeholders and combine with weights
DROP TABLE IF EXISTS tmp_scores;
CREATE TEMP TABLE tmp_scores AS
SELECT
  *,
  CASE WHEN dissolved_oxygen BETWEEN 8 AND 12 THEN 100
       WHEN dissolved_oxygen > 12 THEN GREATEST(0, 100 - (dissolved_oxygen - 12) * 5)
       ELSE GREATEST(0, dissolved_oxygen * 12.5) END AS do_score,
  CASE WHEN ph BETWEEN 7 AND 7.5 THEN 100
       ELSE GREATEST(0, 100 - LEAST(ABS(ph - 7.0), ABS(ph - 7.5)) * 20) END AS ph_score,
  CASE WHEN turbidity IS NULL THEN 100 ELSE GREATEST(0, 100 - turbidity * 2) END AS turb_score,
  CASE WHEN temperature BETWEEN 15 AND 25 THEN 100
       ELSE GREATEST(0, 100 - LEAST(ABS(temperature - 15), ABS(temperature - 25)) * 3) END AS temp_score,
  CASE WHEN nitrate IS NULL THEN 100 ELSE
       CASE WHEN nitrate < 2 THEN 100 WHEN nitrate < 5 THEN 80 WHEN nitrate < 10 THEN 50 ELSE GREATEST(0, 50 - (nitrate - 10) * 5) END
  END AS nitrate_score,
  CASE WHEN phosphate IS NULL THEN 100 ELSE
       CASE WHEN phosphate < 0.1 THEN 100 WHEN phosphate < 0.3 THEN 70 ELSE GREATEST(0, 70 - (phosphate - 0.3) * 50) END
  END AS phosphate_score,
  CASE WHEN heavy_metals IS NULL THEN 100 ELSE
       CASE WHEN heavy_metals < 0.01 THEN 100 WHEN heavy_metals < 0.03 THEN 70 ELSE GREATEST(0, 70 - (heavy_metals - 0.03) * 100) END
  END AS metals_score
FROM tmp_wqi;

-- Combine into WQI
DROP TABLE IF EXISTS tmp_clean_final;
CREATE TEMP TABLE tmp_clean_final AS
SELECT
  id,
  station_id,
  timestamp,
  latitude,
  longitude,
  ph,
  dissolved_oxygen,
  turbidity,
  temperature,
  conductivity,
  nitrate,
  phosphate,
  heavy_metals,
  (do_score * 0.20 + ph_score * 0.15 + turb_score * 0.15 + temp_score * 0.10 + nitrate_score * 0.15 + phosphate_score * 0.10 + metals_score * 0.15)::numeric(5,2) AS water_quality_index,
  CASE
    WHEN (do_score * 0.20 + ph_score * 0.15 + turb_score * 0.15 + temp_score * 0.10 + nitrate_score * 0.15 + phosphate_score * 0.10 + metals_score * 0.15) >= 90 THEN 'Excelente'
    WHEN (do_score * 0.20 + ph_score * 0.15 + turb_score * 0.15 + temp_score * 0.10 + nitrate_score * 0.15 + phosphate_score * 0.10 + metals_score * 0.15) >= 70 THEN 'Buena'
    WHEN (do_score * 0.20 + ph_score * 0.15 + turb_score * 0.15 + temp_score * 0.10 + nitrate_score * 0.15 + phosphate_score * 0.10 + metals_score * 0.15) >= 50 THEN 'Aceptable'
    WHEN (do_score * 0.20 + ph_score * 0.15 + turb_score * 0.15 + temp_score * 0.10 + nitrate_score * 0.15 + phosphate_score * 0.10 + metals_score * 0.15) >= 25 THEN 'Mala'
    ELSE 'Muy Mala'
  END AS quality_category,
  (CASE WHEN (ph < 6 OR ph > 9 OR dissolved_oxygen < 4 OR turbidity > 80 OR heavy_metals > 0.05) THEN TRUE ELSE FALSE END) AS is_anomaly,
  (CASE WHEN ph < 6 OR ph > 9 THEN 'pH extremo' ELSE NULL END) || ' ' ||
  (CASE WHEN dissolved_oxygen < 4 THEN 'Oxígeno bajo' ELSE NULL END) || ' ' ||
  (CASE WHEN turbidity > 80 THEN 'Turbiedad alta' ELSE NULL END) || ' ' ||
  (CASE WHEN heavy_metals > 0.05 THEN 'Metales elevados' ELSE NULL END) AS anomaly_reason,
  now() AS processed_at
FROM tmp_scores;

-- Upsert into clean_water_data replacing same station/timestamp rows for the same date (idempotent loads)
DELETE FROM clean_water_data c
USING (
  SELECT station_id, timestamp FROM tmp_clean_final
) t
WHERE c.station_id = t.station_id AND c.timestamp = t.timestamp;

INSERT INTO clean_water_data (
  station_id, timestamp, latitude, longitude, ph, dissolved_oxygen, turbidity, temperature,
  conductivity, nitrate, phosphate, heavy_metals, water_quality_index, quality_category, is_anomaly, anomaly_reason, processed_at
)
SELECT station_id, timestamp, latitude, longitude, ph, dissolved_oxygen, turbidity, temperature,
  conductivity, nitrate, phosphate, heavy_metals, water_quality_index, quality_category, is_anomaly, anomaly_reason, processed_at
FROM tmp_clean_final;

COMMIT;

-- Final: record count
SELECT COUNT(*) AS cleaned_rows FROM clean_water_data;
