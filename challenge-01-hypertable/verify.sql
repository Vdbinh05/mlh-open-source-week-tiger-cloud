-- ============================================================================
-- MLH Global Hack Week: Open Source Week — Challenge 1
-- Verification Queries for Tiger Cloud Service & `sensor_data` Hypertable
-- ============================================================================

-- 1. Check PostgreSQL and TimescaleDB extension versions
SELECT version() AS postgres_version;

SELECT extname, extversion
FROM pg_extension
WHERE extname = 'timescaledb';

-- 2. Verify `sensor_data` is registered as a TimescaleDB hypertable
SELECT
    hypertable_schema,
    hypertable_name,
    num_dimensions,
    num_chunks,
    compression_enabled
FROM timescaledb_information.hypertables
WHERE hypertable_name = 'sensor_data';

-- 3. Inspect hypertable time partitioning dimension & chunk interval
SELECT
    hypertable_name,
    dimension_number,
    column_name,
    column_type,
    time_interval
FROM timescaledb_information.dimensions
WHERE hypertable_name = 'sensor_data';

-- 4. Inspect automatically created time-partitioned chunks
SELECT
    chunk_schema,
    chunk_name,
    range_start,
    range_end
FROM timescaledb_information.chunks
WHERE hypertable_name = 'sensor_data'
ORDER BY range_start DESC;

-- 5. Verify relational sensor metadata rows
SELECT id, type, location
FROM sensors
ORDER BY id;

-- 6. Verify test SELECT & time-ordered query joined with sensor metadata
SELECT
    sd.time,
    sd.sensor_id,
    s.type,
    s.location,
    sd.temperature,
    sd.humidity,
    sd.cpu
FROM sensor_data sd
JOIN sensors s ON s.id = sd.sensor_id
ORDER BY sd.time DESC
LIMIT 10;

-- 7. Summary row count and time range check
SELECT
    COUNT(*)                  AS total_rows,
    COUNT(DISTINCT sensor_id) AS distinct_sensors,
    MIN(time)                 AS earliest_reading,
    MAX(time)                 AS latest_reading
FROM sensor_data;
