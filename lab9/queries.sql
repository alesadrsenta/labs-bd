SELECT dog_id FROM bookings
UNION
SELECT dog_id FROM sales
ORDER BY dog_id;

SELECT DISTINCT dog_id FROM bookings
UNION ALL
SELECT dog_id FROM sales
ORDER BY dog_id;

SELECT b.breed_id, b.name AS breed, g.code AS gender_code, g.name AS gender
FROM breeds AS b CROSS JOIN dog_genders AS g
ORDER BY b.breed_id, g.code;

SELECT b.breed_id, b.name AS breed, g.code AS gender_code, g.name AS gender
FROM breeds AS b, dog_genders AS g
ORDER BY b.breed_id, g.code;

WITH a AS (SELECT DISTINCT dog_id FROM bookings)
SELECT a.dog_id AS booked_dog_id, s.dog_id AS sold_dog_id
FROM a INNER JOIN sales AS s ON a.dog_id = s.dog_id
ORDER BY booked_dog_id;

WITH a AS (SELECT DISTINCT dog_id FROM bookings)
SELECT dog_id
FROM a INNER JOIN sales USING (dog_id)
ORDER BY dog_id;

WITH a AS (SELECT DISTINCT dog_id FROM bookings)
SELECT a.dog_id AS booked_dog_id, s.dog_id AS sold_dog_id
FROM a LEFT OUTER JOIN sales AS s ON a.dog_id = s.dog_id
ORDER BY booked_dog_id;

WITH a AS (SELECT DISTINCT dog_id FROM bookings)
SELECT a.dog_id AS booked_dog_id, s.dog_id AS sold_dog_id
FROM a INNER JOIN sales AS s ON a.dog_id = s.dog_id
UNION
SELECT a.dog_id, NULL FROM a
WHERE NOT EXISTS (SELECT 1 FROM sales AS s WHERE s.dog_id = a.dog_id)
ORDER BY booked_dog_id;

WITH a AS (SELECT DISTINCT dog_id FROM bookings)
SELECT a.dog_id
FROM a LEFT JOIN sales AS s ON a.dog_id = s.dog_id
WHERE s.dog_id IS NULL
ORDER BY a.dog_id;

SELECT DISTINCT b.dog_id FROM bookings AS b
WHERE NOT EXISTS (SELECT 1 FROM sales AS s WHERE s.dog_id = b.dog_id)
ORDER BY b.dog_id;

WITH a AS (SELECT DISTINCT dog_id FROM bookings)
SELECT a.dog_id AS booked_dog_id, s.dog_id AS sold_dog_id
FROM a RIGHT OUTER JOIN sales AS s ON a.dog_id = s.dog_id
ORDER BY sold_dog_id;

WITH a AS (SELECT DISTINCT dog_id FROM bookings)
SELECT a.dog_id AS booked_dog_id, s.dog_id AS sold_dog_id
FROM a INNER JOIN sales AS s ON a.dog_id = s.dog_id
UNION
SELECT NULL, s.dog_id FROM sales AS s
WHERE NOT EXISTS (SELECT 1 FROM a WHERE a.dog_id = s.dog_id)
ORDER BY sold_dog_id;

WITH a AS (SELECT DISTINCT dog_id FROM bookings)
SELECT s.dog_id
FROM a RIGHT JOIN sales AS s ON a.dog_id = s.dog_id
WHERE a.dog_id IS NULL
ORDER BY s.dog_id;

SELECT s.dog_id FROM sales AS s
WHERE NOT EXISTS (SELECT 1 FROM bookings AS b WHERE b.dog_id = s.dog_id)
ORDER BY s.dog_id;

WITH a AS (SELECT DISTINCT dog_id FROM bookings)
SELECT a.dog_id AS booked_dog_id, s.dog_id AS sold_dog_id
FROM a FULL OUTER JOIN sales AS s ON a.dog_id = s.dog_id
ORDER BY booked_dog_id, sold_dog_id;

WITH a AS (SELECT DISTINCT dog_id FROM bookings)
SELECT a.dog_id AS booked_dog_id, s.dog_id AS sold_dog_id
FROM a LEFT JOIN sales AS s ON a.dog_id = s.dog_id
UNION
SELECT a.dog_id, s.dog_id
FROM a RIGHT JOIN sales AS s ON a.dog_id = s.dog_id
ORDER BY booked_dog_id, sold_dog_id;

WITH a AS (SELECT DISTINCT dog_id FROM bookings)
SELECT a.dog_id AS booked_dog_id, s.dog_id AS sold_dog_id
FROM a LEFT JOIN sales AS s ON a.dog_id = s.dog_id
WHERE s.dog_id IS NULL
UNION
SELECT a.dog_id, s.dog_id
FROM a RIGHT JOIN sales AS s ON a.dog_id = s.dog_id
WHERE a.dog_id IS NULL
ORDER BY booked_dog_id, sold_dog_id;

WITH a AS (SELECT DISTINCT dog_id FROM bookings)
SELECT a.dog_id AS booked_dog_id, s.dog_id AS sold_dog_id
FROM a FULL OUTER JOIN sales AS s ON a.dog_id = s.dog_id
WHERE a.dog_id IS NULL OR s.dog_id IS NULL
ORDER BY booked_dog_id, sold_dog_id;

SELECT d1.dog_id AS first_id, d1.name AS first_dog,
       d2.dog_id AS second_id, d2.name AS second_dog
FROM dogs AS d1 INNER JOIN dogs AS d2 ON d2.dog_id = d1.dog_id + 1
ORDER BY d1.dog_id;

SELECT d.dog_id, d.name, SUM(e.event_count) AS total_events
FROM (
  SELECT dog_id, COUNT(*) AS event_count FROM vet_exams GROUP BY dog_id
  UNION ALL
  SELECT dog_id, COUNT(*) AS event_count FROM vaccinations GROUP BY dog_id
) AS e
INNER JOIN dogs AS d ON d.dog_id = e.dog_id
GROUP BY d.dog_id, d.name
ORDER BY total_events DESC, d.dog_id
LIMIT 10;

SELECT d.dog_id, d.name, b.name AS breed, d.birth_date
FROM dogs AS d
LEFT JOIN vaccinations AS v ON v.dog_id = d.dog_id
INNER JOIN breeds AS b ON b.breed_id = d.breed_id
WHERE v.vaccination_id IS NULL
ORDER BY d.birth_date DESC, d.dog_id
LIMIT 5;

SELECT s.dog_id, d.name AS dog_name, c.client_id,
       c.last_name || ' ' || c.first_name AS client_name,
       s.sold_at, s.final_price / 100.0 AS final_price_rub
FROM bookings AS b
RIGHT JOIN sales AS s ON b.dog_id = s.dog_id
  AND b.client_id = s.client_id AND b.created_at <= s.sold_at
INNER JOIN dogs AS d ON d.dog_id = s.dog_id
INNER JOIN clients AS c ON c.client_id = s.client_id
WHERE b.booking_id IS NULL
ORDER BY s.final_price DESC, s.dog_id
LIMIT 10;

SELECT b.breed_id, b.name AS breed,
       d1.dog_id AS first_id, d1.name AS first_dog,
       d2.dog_id AS second_id, d2.name AS second_dog,
       substr(d1.birth_date, 1, 4) AS birth_year
FROM dogs AS d1 CROSS JOIN dogs AS d2
INNER JOIN breeds AS b ON b.breed_id = d1.breed_id
WHERE d1.breed_id = d2.breed_id
  AND substr(d1.birth_date, 1, 4) = substr(d2.birth_date, 1, 4)
  AND d1.dog_id < d2.dog_id
ORDER BY b.breed_id, birth_year, first_id, second_id
LIMIT 20;

SELECT b.breed_id, b.name AS breed,
       COUNT(DISTINCT d1.dog_id) AS dogs_with_same_birth_year
FROM dogs AS d1 CROSS JOIN dogs AS d2
INNER JOIN breeds AS b ON b.breed_id = d1.breed_id
WHERE d1.breed_id = d2.breed_id
  AND substr(d1.birth_date, 1, 4) = substr(d2.birth_date, 1, 4)
  AND d1.dog_id != d2.dog_id
GROUP BY b.breed_id, b.name
ORDER BY dogs_with_same_birth_year DESC, b.breed_id
LIMIT 10;
