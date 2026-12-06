-- ============================================================================
-- MLH Global Hack Week: Open Source Week — Challenge 3
-- Verification & Performance Benchmark for Continuous Aggregates
--
-- File: challenge-03-continuous-aggregates/verify.sql
-- Purpose:
--   1. Inspect continuous aggregate metadata in timescaledb_information.
--   2. Verify the background refresh policy job is registered and scheduled.
--   3. Summarize materialized hourly buckets in `sensor_data_hourly`.
--   4. Run a dashboard-style query joining `sensor_data_hourly` with `sensors`
--      including rolling 24-hour reading totals.
--   5. Verify 100% result parity between `sensor_data_hourly` and a direct
--      aggregation on raw hypertable `sensor_data`.
--   6. Compare execution plans & timings (EXPLAIN ANALYZE, BUFFERS) between
--      raw hypertable aggregation and the continuous aggregate.
-- ============================================================================

-- 1. Verify Continuous Aggregate metadata
SELECT
    view_schema,
    view_name,
    hypertable_schema,
    hypertable_name,
    materialized_only,
    compression_enabled,
    materialization_hypertable_name
FROM timescaledb_information.continuous_aggregates
WHERE view_name = 'sensor_data_hourly';

-- 2. Verify Continuous Aggregate refresh policy job
SELECT
    job_id,
    application_name,
    proc_name,
    hypertable_name,
    schedule_interval,
    scheduled,
    config
FROM timescaledb_information.jobs
WHERE proc_name = 'policy_refresh_continuous_aggregate'
  AND hypertable_name = 'sensor_data_hourly';

-- 3. Summary overview of materialized hourly buckets
SELECT
    COUNT(*)                                AS total_hourly_buckets,
    COUNT(DISTINCT sensor_id)               AS distinct_sensors,
    SUM(reading_count)                      AS total_readings_aggregated,
    MIN(bucket)                             AS earliest_bucket,
    MAX(bucket)                             AS latest_bucket,
    ROUND(AVG(avg_temperature)::numeric, 2) AS overall_avg_temp_c,
    ROUND(MIN(min_temperature)::numeric, 2) AS overall_min_temp_c,
    ROUND(MAX(max_temperature)::numeric, 2) AS overall_max_temp_c,
    ROUND(AVG(avg_humidity)::numeric, 2)    AS overall_avg_humidity_pct,
    ROUND(AVG(avg_cpu)::numeric, 4)         AS overall_avg_cpu
FROM sensor_data_hourly;

-- 4. Dashboard query: latest hourly metrics enriched with `sensors` metadata
--    and rolling 24-hour reading totals per sensor
SELECT
    h.bucket,
    h.sensor_id,
    s.type                              AS sensor_type,
    s.location                          AS sensor_location,
    h.reading_count,
    ROUND(h.avg_temperature::numeric, 2) AS avg_temp_c,
    ROUND(h.min_temperature::numeric, 2) AS min_temp_c,
    ROUND(h.max_temperature::numeric, 2) AS max_temp_c,
    ROUND(h.avg_humidity::numeric, 2)    AS avg_humidity_pct,
    ROUND(h.avg_cpu::numeric, 4)         AS avg_cpu,
    SUM(h.reading_count) OVER (
        PARTITION BY h.sensor_id
        ORDER BY h.bucket
        ROWS BETWEEN 23 PRECEDING AND CURRENT ROW
    ) AS rolling_24h_readings
FROM sensor_data_hourly h
JOIN sensors s ON s.id = h.sensor_id
ORDER BY h.bucket DESC, h.sensor_id ASC
LIMIT 16;

-- 5. Output consistency / parity check (raw `sensor_data` vs `sensor_data_hourly`)
-- Expected: missing_bucket_count = 0 AND mismatched_metric_count = 0
WITH raw_hourly AS (
    SELECT
        time_bucket('1 hour', time) AS bucket,
        sensor_id,
        COUNT(*)                    AS reading_count,
        AVG(temperature)            AS avg_temperature,
        MIN(temperature)            AS min_temperature,
        MAX(temperature)            AS max_temperature,
        AVG(humidity)               AS avg_humidity,
        MIN(humidity)               AS min_humidity,
        MAX(humidity)               AS max_humidity,
        AVG(cpu)                    AS avg_cpu,
        MIN(cpu)                    AS min_cpu,
        MAX(cpu)                    AS max_cpu
    FROM sensor_data
    GROUP BY bucket, sensor_id
),
cagg_hourly AS (
    SELECT
        bucket,
        sensor_id,
        reading_count,
        avg_temperature,
        min_temperature,
        max_temperature,
        avg_humidity,
        min_humidity,
        max_humidity,
        avg_cpu,
        min_cpu,
        max_cpu
    FROM sensor_data_hourly
)
SELECT
    COUNT(*) FILTER (WHERE r.bucket IS NULL OR c.bucket IS NULL) AS missing_bucket_count,
    COUNT(*) FILTER (
        WHERE r.reading_count IS DISTINCT FROM c.reading_count
           OR ABS(r.avg_temperature - c.avg_temperature) > 1e-6
           OR ABS(r.min_temperature - c.min_temperature) > 1e-6
           OR ABS(r.max_temperature - c.max_temperature) > 1e-6
           OR ABS(r.avg_humidity    - c.avg_humidity)    > 1e-6
           OR ABS(r.min_humidity    - c.min_humidity)    > 1e-6
           OR ABS(r.max_humidity    - c.max_humidity)    > 1e-6
           OR ABS(r.avg_cpu         - c.avg_cpu)         > 1e-6
           OR ABS(r.min_cpu         - c.min_cpu)         > 1e-6
           OR ABS(r.max_cpu         - c.max_cpu)         > 1e-6
    ) AS mismatched_metric_count,
    COUNT(*) AS total_compared_buckets
FROM raw_hourly r
FULL OUTER JOIN cagg_hourly c
  ON r.bucket = c.bucket
 AND r.sensor_id = c.sensor_id;

-- 6A. Performance benchmark — Direct aggregation query on raw hypertable `sensor_data`
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    time_bucket('1 hour', time) AS bucket,
    sensor_id,
    COUNT(*)                    AS reading_count,
    AVG(temperature)            AS avg_temperature,
    MIN(temperature)            AS min_temperature,
    MAX(temperature)            AS max_temperature,
    AVG(humidity)               AS avg_humidity,
    AVG(cpu)                    AS avg_cpu
FROM sensor_data
GROUP BY bucket, sensor_id
ORDER BY bucket DESC, sensor_id ASC;

-- 6B. Performance benchmark — Equivalent query on Continuous Aggregate `sensor_data_hourly`
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    bucket,
    sensor_id,
    reading_count,
    avg_temperature,
    min_temperature,
    max_temperature,
    avg_humidity,
    avg_cpu
FROM sensor_data_hourly
ORDER BY bucket DESC, sensor_id ASC;
