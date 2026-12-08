-- Execute only inside the V3 locked builder image after source-plan acceptance.
-- Parameters are supplied by the adapter, never concatenated from user input:
--   :release_path, :country_code, :min_lon, :max_lon, :min_lat, :max_lat, :output_path
INSTALL httpfs;
INSTALL spatial;
LOAD httpfs;
LOAD spatial;
SET s3_region = 'us-west-2';

COPY (
  SELECT
    id AS overture_id,
    names,
    categories,
    taxonomy,
    confidence,
    websites,
    phones,
    addresses,
    sources,
    bbox,
    geometry
  FROM read_parquet(:release_path)
  WHERE addresses[1].country = :country_code
    AND bbox.xmin >= :min_lon
    AND bbox.xmax <= :max_lon
    AND bbox.ymin >= :min_lat
    AND bbox.ymax <= :max_lat
) TO :output_path (FORMAT PARQUET, COMPRESSION ZSTD);
