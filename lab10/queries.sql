SELECT type, name, tbl_name, sql
FROM sqlite_schema
WHERE name NOT LIKE 'sqlite_%'
ORDER BY type, name;

PRAGMA table_info(dogs);
PRAGMA foreign_key_list(dogs);

PRAGMA integrity_check;
PRAGMA foreign_key_check;

SAVEPOINT lab10_demo;

CREATE TEMP TABLE lab10_demo_prices (
    dog_id INTEGER PRIMARY KEY,
    dog_name TEXT NOT NULL,
    price_kopecks INTEGER CHECK (price_kopecks >= 0)
);

ALTER TABLE lab10_demo_prices ADD COLUMN note TEXT;
CREATE INDEX temp.lab10_demo_prices_price_idx
    ON lab10_demo_prices(price_kopecks);

INSERT INTO lab10_demo_prices (dog_id, dog_name, price_kopecks, note)
SELECT dog_id, name, asking_price, 'Исходная цена'
FROM dogs
WHERE status = 'available';

UPDATE lab10_demo_prices
SET price_kopecks = CAST(ROUND(price_kopecks * 0.95) AS INTEGER),
    note = 'Скидка 5%'
WHERE price_kopecks IS NOT NULL;

SELECT dog_id, dog_name, price_kopecks / 100.0 AS price_rub, note
FROM lab10_demo_prices
ORDER BY price_kopecks DESC, dog_id;

DELETE FROM lab10_demo_prices WHERE price_kopecks IS NULL;
SELECT changes() AS deleted_rows;

CREATE TEMP TABLE lab10_demo_client_id (client_id INTEGER PRIMARY KEY);
INSERT INTO lab10_demo_client_id
SELECT COALESCE(MAX(client_id), 0) + 1 FROM clients;

INSERT INTO clients (client_id, last_name, first_name, middle_name,
                     phone, email, address, registered_at)
SELECT client_id, 'Учебный', 'Клиент', NULL,
       '+7 (900) 000-10-10', 'lab10@example.org', 'Учебный адрес',
       datetime('now', '+3 hours')
FROM lab10_demo_client_id;

SELECT * FROM clients
WHERE client_id = (SELECT client_id FROM lab10_demo_client_id);

UPDATE clients
SET address = 'Обновлённый учебный адрес'
WHERE client_id = (SELECT client_id FROM lab10_demo_client_id);

SELECT client_id, last_name, first_name, address FROM clients
WHERE client_id = (SELECT client_id FROM lab10_demo_client_id);

DELETE FROM clients
WHERE client_id = (SELECT client_id FROM lab10_demo_client_id);
SELECT changes() AS deleted_clients;

DROP INDEX temp.lab10_demo_prices_price_idx;
DROP TABLE temp.lab10_demo_prices;
DROP TABLE temp.lab10_demo_client_id;

ROLLBACK TO lab10_demo;
RELEASE lab10_demo;

SELECT b.breed_id, b.name AS breed, COUNT(*) AS dog_count,
       ROUND(AVG(d.asking_price) / 100.0, 2) AS avg_price_rub
FROM breeds AS b
JOIN dogs AS d ON d.breed_id = b.breed_id
GROUP BY b.breed_id, b.name
HAVING COUNT(*) >= 2
   AND AVG(d.asking_price) > (SELECT AVG(asking_price) FROM dogs)
ORDER BY avg_price_rub DESC, b.breed_id;

SELECT c.client_id, c.last_name, c.first_name
FROM clients AS c
WHERE NOT EXISTS (SELECT 1 FROM sales AS s WHERE s.client_id = c.client_id)
ORDER BY c.last_name, c.first_name, c.client_id;

WITH ranked_dogs AS (
    SELECT dog_id, name, breed_id, asking_price,
           ROW_NUMBER() OVER (
               PARTITION BY breed_id ORDER BY asking_price DESC, dog_id
           ) AS price_rank
    FROM dogs
    WHERE asking_price IS NOT NULL
)
SELECT b.name AS breed, d.dog_id, d.name,
       d.asking_price / 100.0 AS price_rub, d.price_rank
FROM ranked_dogs AS d
JOIN breeds AS b ON b.breed_id = d.breed_id
WHERE d.price_rank <= 3
ORDER BY b.breed_id, d.price_rank;
