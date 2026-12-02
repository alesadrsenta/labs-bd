SELECT d.dog_id, d.name, d.status,
       COALESCE((
           SELECT GROUP_CONCAT(vaccine_name, ', ')
           FROM (
               SELECT DISTINCT v.name AS vaccine_name
               FROM vaccinations AS va
               INNER JOIN vaccine_batches AS vb
                   ON vb.vaccine_batch_id = va.vaccine_batch_id
               INNER JOIN vaccines AS v ON v.vaccine_id = vb.vaccine_id
               WHERE va.dog_id = d.dog_id
               ORDER BY v.name
           ) AS vaccine_names
       ), 'Нет сведений о прививках') AS vaccines_description
FROM dogs AS d
ORDER BY d.dog_id;

SELECT d.dog_id, d.name, d.status,
       COALESCE(vd.vaccines_description,
                'Нет сведений о прививках') AS vaccines_description
FROM dogs AS d
LEFT JOIN (
    SELECT vaccine_names.dog_id,
           GROUP_CONCAT(vaccine_names.vaccine_name, ', ') AS vaccines_description
    FROM (
        SELECT DISTINCT va.dog_id, v.name AS vaccine_name
        FROM vaccinations AS va
        INNER JOIN vaccine_batches AS vb
            ON vb.vaccine_batch_id = va.vaccine_batch_id
        INNER JOIN vaccines AS v ON v.vaccine_id = vb.vaccine_id
        ORDER BY va.dog_id, v.name
    ) AS vaccine_names
    GROUP BY vaccine_names.dog_id
) AS vd ON vd.dog_id = d.dog_id
ORDER BY d.dog_id;

SELECT d.dog_id, d.name, d.birth_date, d.status
FROM dogs AS d
WHERE 2 = (
    SELECT COUNT(*)
    FROM vaccinations AS va
    WHERE va.dog_id = d.dog_id
)
ORDER BY d.dog_id;

SELECT d.dog_id, d.name, d.birth_date, d.status
FROM dogs AS d
WHERE EXISTS (
    SELECT 1
    FROM vaccinations AS va
    INNER JOIN vaccine_batches AS vb
        ON vb.vaccine_batch_id = va.vaccine_batch_id
    INNER JOIN vaccines AS v ON v.vaccine_id = vb.vaccine_id
    WHERE va.dog_id = d.dog_id
      AND v.name IN ('Учебная вакцина A', 'Учебная вакцина B')
)
ORDER BY d.dog_id;

SELECT d.dog_id, d.name, d.birth_date, d.status
FROM dogs AS d
WHERE NOT EXISTS (
    SELECT 1
    FROM vaccinations AS va
    WHERE va.dog_id = d.dog_id
)
ORDER BY d.dog_id
LIMIT 5;

SELECT d.dog_id, d.name, d.birth_date, d.status
FROM dogs AS d
WHERE d.dog_id NOT IN (
    SELECT va.dog_id
    FROM vaccinations AS va
    WHERE va.dog_id IS NOT NULL
)
ORDER BY d.dog_id
LIMIT 5;

SELECT c.client_id, c.last_name, c.first_name,
       (
           SELECT COUNT(*)
           FROM sales AS s
           INNER JOIN (
               SELECT dog_id
               FROM sales
               ORDER BY final_price DESC, dog_id
               LIMIT 5
           ) AS top_sales ON top_sales.dog_id = s.dog_id
           WHERE s.client_id = c.client_id
       ) AS top_sales_count
FROM clients AS c
ORDER BY top_sales_count DESC, c.client_id
LIMIT 10;

SELECT d.dog_id, d.name,
       (
           SELECT COUNT(*)
           FROM vet_exams AS e
           WHERE e.dog_id = d.dog_id
       ) AS exam_count
FROM dogs AS d
ORDER BY exam_count DESC, d.dog_id
LIMIT 10;

SELECT d.dog_id, d.name, COUNT(e.exam_id) AS exam_count
FROM dogs AS d
LEFT JOIN vet_exams AS e ON e.dog_id = d.dog_id
GROUP BY d.dog_id, d.name
ORDER BY exam_count DESC, d.dog_id
LIMIT 10;
