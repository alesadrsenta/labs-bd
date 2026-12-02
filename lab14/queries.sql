PRAGMA foreign_keys = ON;
PRAGMA busy_timeout = 5000;

SELECT sqlite_version() AS sqlite_version;
PRAGMA integrity_check;
PRAGMA foreign_key_check;
PRAGMA page_size;
PRAGMA page_count;
PRAGMA freelist_count;
PRAGMA journal_mode;

SELECT type, name, tbl_name, sql
FROM sqlite_schema
WHERE type IN ('table', 'index') AND name NOT LIKE 'sqlite_%'
ORDER BY type, tbl_name, name;

SELECT 'dogs' AS table_name, COUNT(*) AS row_count FROM dogs
UNION ALL SELECT 'clients', COUNT(*) FROM clients
UNION ALL SELECT 'bookings', COUNT(*) FROM bookings
UNION ALL SELECT 'sales', COUNT(*) FROM sales
UNION ALL SELECT 'vaccinations', COUNT(*) FROM vaccinations
UNION ALL SELECT 'vet_exams', COUNT(*) FROM vet_exams;

EXPLAIN QUERY PLAN
SELECT dog_id, client_id, sold_at, final_price
FROM sales
WHERE strftime('%Y-%m', sold_at) = '2026-10'
ORDER BY sold_at, dog_id;

SELECT dog_id, client_id, sold_at, final_price
FROM sales
WHERE strftime('%Y-%m', sold_at) = '2026-10'
ORDER BY sold_at, dog_id;

EXPLAIN QUERY PLAN
SELECT d.dog_id, d.name
FROM dogs AS d
WHERE (SELECT COUNT(*) FROM vaccinations AS v WHERE v.dog_id = d.dog_id) > 0
ORDER BY d.dog_id;

SELECT d.dog_id, d.name
FROM dogs AS d
WHERE (SELECT COUNT(*) FROM vaccinations AS v WHERE v.dog_id = d.dog_id) > 0
ORDER BY d.dog_id;

EXPLAIN QUERY PLAN
SELECT DISTINCT b.breed_id, b.name
FROM breeds AS b
JOIN dogs AS d ON d.breed_id = b.breed_id
WHERE d.status = 'available'
ORDER BY b.breed_id;

SELECT DISTINCT b.breed_id, b.name
FROM breeds AS b
JOIN dogs AS d ON d.breed_id = b.breed_id
WHERE d.status = 'available'
ORDER BY b.breed_id;

BEGIN IMMEDIATE;
ANALYZE main;
COMMIT;

SELECT tbl, idx, stat FROM sqlite_stat1 ORDER BY tbl, idx;

EXPLAIN QUERY PLAN
SELECT dog_id, client_id, sold_at, final_price
FROM sales
WHERE sold_at >= '2026-10-01' AND sold_at < '2026-11-01'
ORDER BY sold_at, dog_id;

SELECT dog_id, client_id, sold_at, final_price
FROM sales
WHERE sold_at >= '2026-10-01' AND sold_at < '2026-11-01'
ORDER BY sold_at, dog_id;

EXPLAIN QUERY PLAN
SELECT d.dog_id, d.name
FROM dogs AS d
WHERE EXISTS (SELECT 1 FROM vaccinations AS v WHERE v.dog_id = d.dog_id)
ORDER BY d.dog_id;

SELECT d.dog_id, d.name
FROM dogs AS d
WHERE EXISTS (SELECT 1 FROM vaccinations AS v WHERE v.dog_id = d.dog_id)
ORDER BY d.dog_id;

EXPLAIN QUERY PLAN
SELECT b.breed_id, b.name
FROM breeds AS b
WHERE EXISTS (
    SELECT 1 FROM dogs AS d
    WHERE d.breed_id = b.breed_id AND d.status = 'available'
)
ORDER BY b.breed_id;

SELECT b.breed_id, b.name
FROM breeds AS b
WHERE EXISTS (
    SELECT 1 FROM dogs AS d
    WHERE d.breed_id = b.breed_id AND d.status = 'available'
)
ORDER BY b.breed_id;

PRAGMA integrity_check;
PRAGMA foreign_key_check;
PRAGMA page_count;
PRAGMA freelist_count;
