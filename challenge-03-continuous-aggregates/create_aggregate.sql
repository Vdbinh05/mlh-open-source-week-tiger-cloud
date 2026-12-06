-- ============================================================================
-- MLH Global Hack Week: Open Source Week — Challenge 3
-- Accelerate Dashboards with Continuous Aggregates (Tiger Cloud / TimescaleDB)
--
-- File: challenge-03-continuous-aggregates/create_aggregate.sql
-- Official Challenge URL:
--   https://www.mlh.com/events/global-hack-week-open-source-week-1e/challenges/01a2416e-1960-5d23-6659-5c8f8cec5b7e
--
-- Purpose:
--   1. Create the hourly Continuous Aggregate (CAGG) `sensor_data_hourly` on
--      the `sensor_data` hypertable using time_bucket('1 hour', time).
--   2. Pre-compute reading_count and avg/min/max for temperature, humidity,
--      and cpu per (bucket, sensor_id).
--   3. Materialize all historical buckets with CALL refresh_continuous_aggregate.
--   4. Register an automatic background refresh policy via
--      add_continuous_aggregate_policy.
--
-- Note:
--   CREATE MATERIALIZED VIEW ... WITH (timescaledb.continuous) and
--   CALL refresh_continuous_aggregate(...) must run outside an explicit
--   BEGIN/COMMIT transaction block (autocommit mode).
-- ============================================================================

-- Remove any prior version of this continuous aggregate for clean re-runs
DROP MATERIALIZED VIEW IF EXISTS sensor_data_hourly CASCADE;

-- 1. Create the hourly Continuous Aggregate on hypertable `sensor_data`
-- Explicitly enable real-time aggregation (timescaledb.materialized_only = false)
-- so queries seamlessly combine pre-computed materialized buckets with any newly
-- ingested unmaterialized rows.
CREATE MATERIALIZED VIEW sensor_data_hourly
WITH (timescaledb.continuous, timescaledb.materialized_only = false) AS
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
WITH NO DATA;

-- 2. Materialize all existing historical buckets immediately
CALL refresh_continuous_aggregate('sensor_data_hourly', NULL, NULL);

-- 3. Attach an automatic background refresh policy for ongoing ingestion
-- Refreshes the trailing 30-day window every hour while keeping a 1-hour
-- end_offset so actively written buckets settle before materialization.
SELECT add_continuous_aggregate_policy(
    'sensor_data_hourly',
    start_offset      => INTERVAL '30 days',
    end_offset        => INTERVAL '1 hour',
    schedule_interval => INTERVAL '1 hour',
    if_not_exists     => TRUE
);
