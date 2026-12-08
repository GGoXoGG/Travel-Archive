-- OPTIONAL physical accelerator only if final production device benchmarks beat
-- the default (lat, lon, id) B-tree. It never becomes canonical truth.
CREATE VIRTUAL TABLE poi_spatial_rtree USING rtree(
  poi_id,
  min_lat, max_lat,
  min_lon, max_lon
);

-- Build population:
-- INSERT INTO poi_spatial_rtree(poi_id,min_lat,max_lat,min_lon,max_lon)
-- SELECT id,lat,lat,lon,lon FROM pois;
--
-- Always join back to `pois` and apply exact radial distance after candidate pruning.
