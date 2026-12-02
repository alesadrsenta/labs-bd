SELECT d.dog_id, d.name, b.name AS breed, d.status,
       d.asking_price / 100.0 AS price_rub
FROM dogs AS d
JOIN breeds AS b ON b.breed_id = d.breed_id
ORDER BY d.asking_price DESC, d.dog_id;

SELECT b.name AS breed, COUNT(*) AS dog_count
FROM dogs AS d
JOIN breeds AS b ON b.breed_id = d.breed_id
WHERE d.status = 'available'
GROUP BY b.breed_id, b.name
ORDER BY dog_count DESC, b.breed_id
LIMIT 10;

SELECT dog_id, name, status, asking_price / 100.0 AS price_rub
FROM dogs
WHERE (status = 'available' OR status = 'reserved')
ORDER BY asking_price DESC, dog_id;

SELECT dog_id, name, asking_price / 100.0 AS price_rub
FROM dogs
WHERE status = 'available' AND asking_price BETWEEN 6000000 AND 9000000
ORDER BY asking_price, dog_id;

SELECT b.name AS breed, COUNT(*) AS dog_count,
       COUNT(d.asking_price) AS priced_count,
       MIN(d.asking_price) / 100.0 AS min_rub,
       MAX(d.asking_price) / 100.0 AS max_rub,
       ROUND(AVG(d.asking_price) / 100.0, 2) AS avg_rub
FROM breeds AS b
JOIN dogs AS d ON d.breed_id = b.breed_id
GROUP BY b.breed_id, b.name
ORDER BY avg_rub DESC, b.breed_id;

SELECT b.name AS breed, COUNT(*) AS dog_count
FROM breeds AS b
JOIN dogs AS d ON d.breed_id = b.breed_id
GROUP BY b.breed_id, b.name
HAVING COUNT(*) >= 3
ORDER BY dog_count DESC, b.breed_id;

SELECT substr(sold_at, 1, 7) AS sale_month, COUNT(*) AS sale_count,
       SUM(final_price) / 100.0 AS revenue_rub,
       ROUND(AVG(final_price) / 100.0, 2) AS avg_sale_rub
FROM sales
GROUP BY substr(sold_at, 1, 7)
ORDER BY sale_month DESC;

SELECT c.client_id, c.last_name, c.first_name, COUNT(s.dog_id) AS purchase_count,
       COALESCE(SUM(s.final_price), 0) / 100.0 AS total_rub
FROM clients AS c
LEFT JOIN sales AS s ON s.client_id = c.client_id
GROUP BY c.client_id, c.last_name, c.first_name
ORDER BY total_rub DESC, c.client_id;

SELECT bk.booking_id, d.name AS dog_name, c.last_name, c.first_name, bk.expires_at
FROM bookings AS bk
JOIN dogs AS d ON d.dog_id = bk.dog_id
JOIN clients AS c ON c.client_id = bk.client_id
WHERE bk.state = 'active' AND bk.created_at <= '2026-11-09 12:00:00'
  AND bk.expires_at > '2026-11-09 12:00:00'
ORDER BY bk.expires_at, bk.booking_id;

SELECT d.name AS dog_name, v.name AS vaccine, vb.manufactured_at,
       vc.administered_at, vc.next_at
FROM vaccinations AS vc
JOIN dogs AS d ON d.dog_id = vc.dog_id
JOIN vaccine_batches AS vb ON vb.vaccine_batch_id = vc.vaccine_batch_id
JOIN vaccines AS v ON v.vaccine_id = vb.vaccine_id
WHERE d.dog_id = 1
ORDER BY vc.administered_at DESC, vc.vaccination_id;

SELECT d.dog_id, d.name
FROM dogs AS d
WHERE NOT EXISTS (SELECT 1 FROM vaccinations AS v WHERE v.dog_id = d.dog_id)
ORDER BY d.dog_id;

SELECT dog_id, name, asking_price / 100.0 AS price_rub
FROM dogs
WHERE asking_price > (SELECT AVG(asking_price) FROM dogs)
ORDER BY asking_price DESC, dog_id
LIMIT 5;

SELECT dog_id, name, status FROM dogs
WHERE asking_price IS NULL
ORDER BY dog_id;
