-- transform_aggregates.sql
-- Generates daily aggregates, alerts and data mart using SQL

BEGIN;

-- 1. Create daily aggregates
DELETE FROM daily_water_stats WHERE date >= CURRENT_DATE - INTERVAL '7 days';

INSERT INTO daily_water_stats (
  date, station_id, total_readings, avg_ph, avg_dissolved_oxygen, avg_turbidity,
  avg_temperature, avg_conductivity, avg_nitrate, avg_phosphate, avg_heavy_metals,
  avg_wqi, anomaly_count, excellent_readings, good_readings, acceptable_readings,
  poor_readings, very_poor_readings, created_at
)
SELECT
  date_trunc('day', timestamp)::date AS date,
  station_id,
  COUNT(*) AS total_readings,
  AVG(ph)::numeric(4,2) AS avg_ph,
  AVG(dissolved_oxygen)::numeric(6,2) AS avg_dissolved_oxygen,
  AVG(turbidity)::numeric(8,2) AS avg_turbidity,
  AVG(temperature)::numeric(5,2) AS avg_temperature,
  AVG(conductivity)::numeric(8,2) AS avg_conductivity,
  AVG(nitrate)::numeric(6,3) AS avg_nitrate,
  AVG(phosphate)::numeric(6,3) AS avg_phosphate,
  AVG(heavy_metals)::numeric(6,4) AS avg_heavy_metals,
  AVG(water_quality_index)::numeric(5,2) AS avg_wqi,
  SUM(CASE WHEN is_anomaly THEN 1 ELSE 0 END) AS anomaly_count,
  SUM(CASE WHEN quality_category = 'Excelente' THEN 1 ELSE 0 END) AS excellent_readings,
  SUM(CASE WHEN quality_category = 'Buena' THEN 1 ELSE 0 END) AS good_readings,
  SUM(CASE WHEN quality_category = 'Aceptable' THEN 1 ELSE 0 END) AS acceptable_readings,
  SUM(CASE WHEN quality_category = 'Mala' THEN 1 ELSE 0 END) AS poor_readings,
  SUM(CASE WHEN quality_category = 'Muy Mala' THEN 1 ELSE 0 END) AS very_poor_readings,
  now() AS created_at
FROM clean_water_data
WHERE timestamp >= CURRENT_DATE - INTERVAL '7 days'
GROUP BY 1,2;

-- 2. Generate alerts (upsert recent alerts)
DELETE FROM quality_alerts WHERE timestamp >= CURRENT_DATE - INTERVAL '7 days';

INSERT INTO quality_alerts (
  station_id, timestamp, alert_type, parameter_name, measured_value, threshold_value, severity, description, created_at
)
SELECT
  station_id,
  timestamp,
  CASE
    WHEN ph < 5.5 THEN 'critical_ph_low'
    WHEN ph > 9.0 THEN 'critical_ph_high'
    WHEN dissolved_oxygen < 3.0 THEN 'critical_oxygen'
    WHEN turbidity > 100 THEN 'high_turbidity'
    WHEN nitrate > 10 THEN 'high_nitrate'
    WHEN phosphate > 0.5 THEN 'high_phosphate'
    WHEN heavy_metals > 0.05 THEN 'high_metals'
    WHEN temperature < 10 OR temperature > 32 THEN 'extreme_temperature'
    ELSE NULL
  END AS alert_type,
  CASE
    WHEN ph < 5.5 OR ph > 9.0 THEN 'ph'
    WHEN dissolved_oxygen < 3.0 THEN 'dissolved_oxygen'
    WHEN turbidity > 100 THEN 'turbidity'
    WHEN nitrate > 10 THEN 'nitrate'
    WHEN phosphate > 0.5 THEN 'phosphate'
    WHEN heavy_metals > 0.05 THEN 'heavy_metals'
    WHEN temperature < 10 OR temperature > 32 THEN 'temperature'
    ELSE NULL
  END AS parameter_name,
  GREATEST(ph, dissolved_oxygen, turbidity, nitrate, phosphate, heavy_metals, temperature) AS measured_value,
  NULL::numeric AS threshold_value,
  CASE
    WHEN ph < 5.5 OR ph > 9.0 OR dissolved_oxygen < 3.0 OR heavy_metals > 0.05 THEN 'critical'
    WHEN turbidity > 100 THEN 'high'
    ELSE 'medium'
  END AS severity,
  NULL::text AS description,
  now() AS created_at
FROM clean_water_data
WHERE (
  ph < 5.5 OR ph > 9.0 OR dissolved_oxygen < 3.0 OR turbidity > 100 OR nitrate > 10 OR phosphate > 0.5 OR heavy_metals > 0.05 OR temperature < 10 OR temperature > 32
)
AND timestamp >= CURRENT_DATE - INTERVAL '7 days';

-- 3. Populate water_quality_mart (replace daily rows)
DELETE FROM water_quality_mart WHERE date >= CURRENT_DATE - INTERVAL '7 days';

INSERT INTO water_quality_mart (
  date, station_id, station_name, watershed, latitude, longitude,
  total_readings, avg_wqi, quality_category, avg_ph, avg_dissolved_oxygen,
  avg_turbidity, avg_temperature, anomaly_count, alert_count, compliance_rate, created_at
)
SELECT
  d.date,
  d.station_id,
  sm.station_name,
  sm.watershed,
  sm.latitude,
  sm.longitude,
  d.total_readings,
  d.avg_wqi,
  CASE
    WHEN d.avg_wqi >= 90 THEN 'Excelente'
    WHEN d.avg_wqi >= 70 THEN 'Buena'
    WHEN d.avg_wqi >= 50 THEN 'Aceptable'
    WHEN d.avg_wqi >= 25 THEN 'Mala'
    ELSE 'Muy Mala'
  END AS quality_category,
  d.avg_ph,
  d.avg_dissolved_oxygen,
  d.avg_turbidity,
  d.avg_temperature,
  d.anomaly_count,
  COALESCE(a.alert_count, 0) AS alert_count,
  COALESCE(d.excellent_readings + d.good_readings, 0)::numeric / GREATEST(d.total_readings, 1) * 100.0 AS compliance_rate,
  now() AS created_at
FROM daily_water_stats d
LEFT JOIN (
  SELECT station_id, date_trunc('day', timestamp)::date AS date, COUNT(*) AS alert_count
  FROM quality_alerts
  WHERE timestamp >= CURRENT_DATE - INTERVAL '7 days'
  GROUP BY 1,2
) a ON a.station_id = d.station_id AND a.date = d.date
LEFT JOIN station_metadata sm ON sm.station_id = d.station_id
WHERE d.date >= CURRENT_DATE - INTERVAL '7 days';

COMMIT;

SELECT 'OK' as status;
