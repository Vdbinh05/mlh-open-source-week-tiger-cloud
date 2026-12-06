-- ============================================================================
-- MLH Global Hack Week: Open Source Week — Challenge 2
-- Simulated IoT Dataset Verification & Analytical Queries
-- Official Guide: https://www.tigerdata.com/docs/learn/tutorials/simulate-iot-sensor-data
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Dataset Overview: Row Count, Sensor Coverage, and Time Range
-- ----------------------------------------------------------------------------
SELECT
    COUNT(*)                  AS total_rows,
    COUNT(DISTINCT sensor_id) AS sensor_count,
    MIN(time)                 AS min_time,
    MAX(time)                 AS max_time,
    MAX(time) - MIN(time)     AS covered_duration
FROM sensor_data;

-- ----------------------------------------------------------------------------
-- 2. Overall Summary Statistics (Temperature, Humidity, CPU)
-- ----------------------------------------------------------------------------
SELECT
    ROUND(MIN(temperature)::numeric, 2)                                      AS min_temp_c,
    ROUND(AVG(temperature)::numeric, 2)                                      AS avg_temp_c,
    ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY temperature)::numeric, 2) AS p50_temp_c,
    ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY temperature)::numeric, 2) AS p95_temp_c,
    ROUND(MAX(temperature)::numeric, 2)                                      AS max_temp_c,
    ROUND(STDDEV(temperature)::numeric, 2)                                   AS stddev_temp_c,
    ROUND(MIN(humidity)::numeric, 2)                                         AS min_humidity_pct,
    ROUND(AVG(humidity)::numeric, 2)                                         AS avg_humidity_pct,
    ROUND(MAX(humidity)::numeric, 2)                                         AS max_humidity_pct,
    ROUND(MIN(cpu)::numeric, 4)                                              AS min_cpu,
    ROUND(AVG(cpu)::numeric, 4)                                              AS avg_cpu,
    ROUND(MAX(cpu)::numeric, 4)                                              AS max_cpu
FROM sensor_data;

-- ----------------------------------------------------------------------------
-- 3. Per-Sensor Breakdown (Joined with Relational Metadata)
-- ----------------------------------------------------------------------------
SELECT
    s.id                                AS sensor_id,
    s.type,
    s.location,
    COUNT(sd.time)                      AS reading_count,
    ROUND(MIN(sd.temperature)::numeric, 2) AS min_temp_c,
    ROUND(AVG(sd.temperature)::numeric, 2) AS avg_temp_c,
    ROUND(MAX(sd.temperature)::numeric, 2) AS max_temp_c,
    ROUND(AVG(sd.humidity)::numeric, 2)    AS avg_humidity_pct,
    ROUND(AVG(sd.cpu)::numeric, 4)         AS avg_cpu
FROM sensors s
LEFT JOIN sensor_data sd ON sd.sensor_id = s.id
GROUP BY s.id, s.type, s.location
ORDER BY s.id;

-- ----------------------------------------------------------------------------
-- 4. Official Guide Query A: Average Temperature & CPU by 30-Minute Windows
-- ----------------------------------------------------------------------------
SELECT
    time_bucket('30 minutes', time)        AS period,
    ROUND(AVG(temperature)::numeric, 2)    AS avg_temp,
    ROUND(AVG(humidity)::numeric, 2)       AS avg_humidity,
    ROUND(AVG(cpu)::numeric, 4)            AS avg_cpu
FROM sensor_data
GROUP BY period
ORDER BY period DESC
LIMIT 12;

-- ----------------------------------------------------------------------------
-- 5. Official Guide Query B: Avg & Last Temperature, Avg CPU (30-Min Windows)
-- ----------------------------------------------------------------------------
SELECT
    time_bucket('30 minutes', time)        AS period,
    ROUND(AVG(temperature)::numeric, 2)    AS avg_temp,
    ROUND(last(temperature, time)::numeric, 2) AS last_temp,
    ROUND(AVG(cpu)::numeric, 4)            AS avg_cpu
FROM sensor_data
GROUP BY period
ORDER BY period DESC
LIMIT 12;

-- ----------------------------------------------------------------------------
-- 6. Official Guide Query C: Join Time-Series Data with Sensor Metadata
-- ----------------------------------------------------------------------------
SELECT
    sensors.location,
    time_bucket('30 minutes', sensor_data.time)         AS period,
    ROUND(AVG(sensor_data.temperature)::numeric, 2)     AS avg_temp,
    ROUND(last(sensor_data.temperature, sensor_data.time)::numeric, 2) AS last_temp,
    ROUND(AVG(sensor_data.humidity)::numeric, 2)        AS avg_humidity,
    ROUND(AVG(sensor_data.cpu)::numeric, 4)             AS avg_cpu
FROM sensor_data
JOIN sensors ON sensor_data.sensor_id = sensors.id
GROUP BY period, sensors.location
ORDER BY period DESC, sensors.location
LIMIT 16;

-- ----------------------------------------------------------------------------
-- 7. Data Quality Checks: NULLs, Out-of-Range Values, and Duplicates
-- ----------------------------------------------------------------------------
SELECT
    COUNT(*) FILTER (WHERE time IS NULL)                                   AS null_time,
    COUNT(*) FILTER (WHERE sensor_id IS NULL)                              AS null_sensor_id,
    COUNT(*) FILTER (WHERE temperature IS NULL)                            AS null_temperature,
    COUNT(*) FILTER (WHERE humidity IS NULL)                               AS null_humidity,
    COUNT(*) FILTER (WHERE cpu IS NULL)                                    AS null_cpu,
    COUNT(*) FILTER (WHERE temperature < -40 OR temperature > 100)         AS out_of_range_temp,
    COUNT(*) FILTER (WHERE humidity < 0 OR humidity > 100)                 AS out_of_range_humidity,
    COUNT(*) FILTER (WHERE cpu < 0 OR cpu > 1)                             AS out_of_range_cpu
FROM sensor_data;

-- Duplicate (time, sensor_id) check (should return 0)
SELECT COUNT(*) AS duplicate_timestamp_sensor_pairs
FROM (
    SELECT time, sensor_id
    FROM sensor_data
    GROUP BY time, sensor_id
    HAVING COUNT(*) > 1
) dupes;

-- ----------------------------------------------------------------------------
-- 8. Anomaly Detection: Readings > 3 Standard Deviations Above Sensor Mean
-- ----------------------------------------------------------------------------
WITH sensor_stats AS (
    SELECT
        sensor_id,
        AVG(temperature)    AS mean_temp,
        STDDEV(temperature) AS sd_temp
    FROM sensor_data
    GROUP BY sensor_id
)
SELECT
    s.location,
    sd.sensor_id,
    COUNT(*)                                AS anomaly_count,
    ROUND(MIN(sd.temperature)::numeric, 2)  AS min_anomaly_temp_c,
    ROUND(MAX(sd.temperature)::numeric, 2)  AS max_anomaly_temp_c
FROM sensor_data sd
JOIN sensor_stats st ON st.sensor_id = sd.sensor_id
JOIN sensors s       ON s.id = sd.sensor_id
WHERE sd.temperature > st.mean_temp + 3.0 * st.sd_temp
GROUP BY s.location, sd.sensor_id
ORDER BY sd.sensor_id;

-- ----------------------------------------------------------------------------
-- 9. Hypertable Chunk Inspection (TimescaleDB / Tiger Cloud)
-- ----------------------------------------------------------------------------
SELECT
    chunk_schema,
    chunk_name,
    range_start,
    range_end,
    is_compressed
FROM timescaledb_information.chunks
WHERE hypertable_name = 'sensor_data'
ORDER BY range_start;
