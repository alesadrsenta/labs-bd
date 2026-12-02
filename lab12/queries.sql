PRAGMA foreign_keys = ON;
PRAGMA busy_timeout = 5000;

CREATE TEMP TABLE lab12_assert (ok INTEGER NOT NULL);

PRAGMA read_uncommitted = OFF;
BEGIN IMMEDIATE TRANSACTION;

INSERT OR ROLLBACK INTO temp.lab12_assert (ok)
SELECT CASE WHEN
    EXISTS (SELECT 1 FROM clients WHERE client_id = 1)
    AND EXISTS (SELECT 1 FROM dogs WHERE dog_id = 1 AND status = 'available')
    AND NOT EXISTS (SELECT 1 FROM sales WHERE dog_id = 1)
    AND NOT EXISTS (SELECT 1 FROM bookings WHERE dog_id = 1 AND state = 'active')
    THEN 1 END;

INSERT OR ROLLBACK INTO bookings (dog_id, client_id, created_at, expires_at, state)
VALUES (1, 1, '2026-11-23 12:00:00', '2026-11-26 12:00:00', 'active');

UPDATE OR ROLLBACK dogs
SET status = 'reserved'
WHERE dog_id = 1 AND status = 'available';

INSERT OR ROLLBACK INTO temp.lab12_assert (ok)
SELECT CASE WHEN changes() = 1 THEN 1 END;

INSERT OR ROLLBACK INTO temp.lab12_assert (ok)
SELECT CASE WHEN EXISTS (
    SELECT 1 FROM dogs AS d
    JOIN bookings AS b ON b.dog_id = d.dog_id
    WHERE d.dog_id = 1 AND d.status = 'reserved'
      AND b.client_id = 1 AND b.state = 'active'
      AND b.created_at = '2026-11-23 12:00:00'
      AND b.expires_at = '2026-11-26 12:00:00'
) THEN 1 END;

COMMIT;

SELECT d.dog_id, d.name, d.status, b.booking_id, b.client_id,
       b.created_at, b.expires_at, b.state
FROM dogs AS d
JOIN bookings AS b ON b.dog_id = d.dog_id
WHERE d.dog_id = 1 AND b.state = 'active';

PRAGMA read_uncommitted = OFF;
BEGIN IMMEDIATE TRANSACTION;

INSERT OR ROLLBACK INTO temp.lab12_assert (ok)
SELECT CASE WHEN
    EXISTS (SELECT 1 FROM clients WHERE client_id = 1)
    AND EXISTS (SELECT 1 FROM dogs WHERE dog_id = 1 AND status = 'reserved')
    AND NOT EXISTS (SELECT 1 FROM sales WHERE dog_id = 1)
    AND (SELECT COUNT(*) FROM bookings
         WHERE dog_id = 1 AND state = 'active') = 1
    AND EXISTS (
        SELECT 1 FROM bookings
        WHERE dog_id = 1 AND client_id = 1 AND state = 'active'
          AND created_at <= '2026-11-23 12:30:00'
          AND expires_at > '2026-11-23 12:30:00'
    ) THEN 1 END;

INSERT OR ROLLBACK INTO sales (dog_id, client_id, sold_at, final_price)
VALUES (1, 1, '2026-11-23 12:30:00', 6500000);

UPDATE OR ROLLBACK bookings
SET state = 'completed'
WHERE dog_id = 1 AND client_id = 1 AND state = 'active'
  AND created_at <= '2026-11-23 12:30:00'
  AND expires_at > '2026-11-23 12:30:00';

INSERT OR ROLLBACK INTO temp.lab12_assert (ok)
SELECT CASE WHEN changes() = 1 THEN 1 END;

UPDATE OR ROLLBACK dogs
SET status = 'sold'
WHERE dog_id = 1 AND status = 'reserved';

INSERT OR ROLLBACK INTO temp.lab12_assert (ok)
SELECT CASE WHEN changes() = 1 THEN 1 END;

INSERT OR ROLLBACK INTO temp.lab12_assert (ok)
SELECT CASE WHEN
    EXISTS (SELECT 1 FROM sales
            WHERE dog_id = 1 AND client_id = 1 AND final_price = 6500000
              AND sold_at = '2026-11-23 12:30:00')
    AND EXISTS (SELECT 1 FROM dogs WHERE dog_id = 1 AND status = 'sold')
    AND NOT EXISTS (SELECT 1 FROM bookings WHERE dog_id = 1 AND state = 'active')
    AND EXISTS (SELECT 1 FROM bookings
                WHERE dog_id = 1 AND client_id = 1 AND state = 'completed'
                  AND created_at <= '2026-11-23 12:30:00'
                  AND expires_at > '2026-11-23 12:30:00')
    THEN 1 END;

COMMIT;

SELECT d.dog_id, d.name, d.status, s.client_id, s.sold_at,
       s.final_price / 100.0 AS final_price_rub
FROM dogs AS d
JOIN sales AS s ON s.dog_id = d.dog_id
WHERE d.dog_id = 1;

DROP TABLE temp.lab12_assert;
