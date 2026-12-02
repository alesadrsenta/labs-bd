PRAGMA foreign_keys = ON;
BEGIN;

CREATE TABLE dog_statuses (
  code TEXT NOT NULL PRIMARY KEY,
  name TEXT NOT NULL UNIQUE
) STRICT;

CREATE TABLE booking_states (
  code TEXT NOT NULL PRIMARY KEY,
  name TEXT NOT NULL UNIQUE
) STRICT;

CREATE TABLE dog_genders (
  code TEXT NOT NULL PRIMARY KEY,
  name TEXT NOT NULL UNIQUE
) STRICT;

CREATE TABLE breeds (
  breed_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  description TEXT NULL,
  PRIMARY KEY (breed_id),
  CONSTRAINT uq_breed_name UNIQUE (name)
) STRICT;

CREATE TABLE clients (
  client_id INTEGER NOT NULL,
  last_name TEXT NOT NULL,
  first_name TEXT NOT NULL,
  middle_name TEXT NULL,
  phone TEXT NOT NULL,
  email TEXT NULL,
  address TEXT NULL,
  registered_at TEXT NOT NULL,
  PRIMARY KEY (client_id)
) STRICT;

CREATE TABLE vaccines (
  vaccine_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  PRIMARY KEY (vaccine_id)
) STRICT;

CREATE TABLE diseases (
  disease_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  PRIMARY KEY (disease_id),
  CONSTRAINT uq_disease_name UNIQUE (name)
) STRICT;

CREATE TABLE dogs (
  dog_id INTEGER NOT NULL,
  breed_id INTEGER NOT NULL,
  tattoo TEXT NULL,
  name TEXT NOT NULL,
  gender TEXT NOT NULL REFERENCES dog_genders(code) ON DELETE RESTRICT ON UPDATE RESTRICT,
  birth_date TEXT NOT NULL,
  color TEXT NOT NULL,
  asking_price INTEGER NULL,
  status TEXT NOT NULL DEFAULT 'available' REFERENCES dog_statuses(code) ON DELETE RESTRICT ON UPDATE RESTRICT,
  description TEXT NULL,
  PRIMARY KEY (dog_id),
  CONSTRAINT uq_dog_tattoo UNIQUE (tattoo),
  CONSTRAINT ck_dog_price CHECK (asking_price IS NULL OR asking_price >= 0),
  CONSTRAINT fk_dog_breed FOREIGN KEY (breed_id) REFERENCES breeds (breed_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE pedigrees (
  dog_id INTEGER NOT NULL,
  number TEXT NOT NULL,
  father_info TEXT NULL,
  mother_info TEXT NULL,
  document_url TEXT NULL,
  origin_notes TEXT NULL,
  PRIMARY KEY (dog_id),
  CONSTRAINT uq_pedigree_number UNIQUE (number),
  CONSTRAINT fk_pedigree_dog FOREIGN KEY (dog_id) REFERENCES dogs (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE bookings (
  booking_id INTEGER NOT NULL,
  dog_id INTEGER NOT NULL,
  client_id INTEGER NOT NULL,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at TEXT NOT NULL,
  state TEXT NOT NULL DEFAULT 'active' REFERENCES booking_states(code) ON DELETE RESTRICT ON UPDATE RESTRICT,
  PRIMARY KEY (booking_id),
  CONSTRAINT ck_booking_dates CHECK (expires_at > created_at),
  CONSTRAINT fk_booking_dog FOREIGN KEY (dog_id) REFERENCES dogs (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_booking_client FOREIGN KEY (client_id) REFERENCES clients (client_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE sales (
  dog_id INTEGER NOT NULL,
  client_id INTEGER NOT NULL,
  sold_at TEXT NOT NULL,
  final_price INTEGER NOT NULL,
  PRIMARY KEY (dog_id),
  CONSTRAINT ck_sale_price CHECK (final_price >= 0),
  CONSTRAINT fk_sale_dog FOREIGN KEY (dog_id) REFERENCES dogs (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_sale_client FOREIGN KEY (client_id) REFERENCES clients (client_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE vaccine_batches (
  vaccine_batch_id INTEGER NOT NULL,
  vaccine_id INTEGER NOT NULL,
  manufactured_at TEXT NOT NULL,
  PRIMARY KEY (vaccine_batch_id),
  CONSTRAINT fk_batch_vaccine FOREIGN KEY (vaccine_id) REFERENCES vaccines (vaccine_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE vaccinations (
  vaccination_id INTEGER NOT NULL,
  dog_id INTEGER NOT NULL,
  vaccine_batch_id INTEGER NOT NULL,
  administered_at TEXT NOT NULL,
  next_at TEXT NULL,
  PRIMARY KEY (vaccination_id),
  CONSTRAINT ck_vaccination_dates CHECK (next_at IS NULL OR next_at >= administered_at),
  CONSTRAINT fk_vaccination_dog FOREIGN KEY (dog_id) REFERENCES dogs (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_vaccination_batch FOREIGN KEY (vaccine_batch_id) REFERENCES vaccine_batches (vaccine_batch_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE vet_exams (
  exam_id INTEGER NOT NULL,
  dog_id INTEGER NOT NULL,
  exam_date TEXT NOT NULL,
  notes TEXT NULL,
  PRIMARY KEY (exam_id),
  CONSTRAINT fk_exam_dog FOREIGN KEY (dog_id) REFERENCES dogs (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE exam_diagnoses (
  exam_diagnosis_id INTEGER NOT NULL,
  exam_id INTEGER NOT NULL,
  disease_id INTEGER NOT NULL,
  conclusion TEXT NULL,
  PRIMARY KEY (exam_diagnosis_id),
  CONSTRAINT uq_exam_disease UNIQUE (exam_id, disease_id),
  CONSTRAINT fk_diagnosis_exam FOREIGN KEY (exam_id) REFERENCES vet_exams (exam_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_diagnosis_disease FOREIGN KEY (disease_id) REFERENCES diseases (disease_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE treatments (
  treatment_id INTEGER NOT NULL,
  exam_diagnosis_id INTEGER NOT NULL,
  treatment_plan TEXT NOT NULL,
  PRIMARY KEY (treatment_id),
  CONSTRAINT fk_treatment_diagnosis FOREIGN KEY (exam_diagnosis_id) REFERENCES exam_diagnoses (exam_diagnosis_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE UNIQUE INDEX uq_booking_active_dog ON bookings(dog_id) WHERE state = 'active';

CREATE INDEX ix_dog_breed_status ON dogs (breed_id, status);
CREATE INDEX ix_dog_status ON dogs (status);
CREATE INDEX ix_booking_dog ON bookings (dog_id);
CREATE INDEX ix_booking_client ON bookings (client_id);
CREATE INDEX ix_booking_state_expiry ON bookings (state, expires_at);
CREATE INDEX ix_sale_client ON sales (client_id);
CREATE INDEX ix_sale_date ON sales (sold_at);
CREATE INDEX ix_batch_vaccine ON vaccine_batches (vaccine_id);
CREATE INDEX ix_vaccination_dog_date ON vaccinations (dog_id, administered_at);
CREATE INDEX ix_vaccination_batch ON vaccinations (vaccine_batch_id);
CREATE INDEX ix_vaccination_next ON vaccinations (next_at);
CREATE INDEX ix_exam_dog_date ON vet_exams (dog_id, exam_date);
CREATE INDEX ix_diagnosis_disease ON exam_diagnoses (disease_id);
CREATE INDEX ix_treatment_diagnosis ON treatments (exam_diagnosis_id);

CREATE TRIGGER ck_dog_birth_date_insert
BEFORE INSERT ON dogs
WHEN NEW.birth_date > date('now', '+3 hours')
BEGIN
  SELECT RAISE(ABORT, 'ck_dog_birth_date: birth date cannot be in the future');
END;

CREATE TRIGGER ck_dog_birth_date_update
BEFORE UPDATE OF birth_date ON dogs
WHEN NEW.birth_date > date('now', '+3 hours')
BEGIN
  SELECT RAISE(ABORT, 'ck_dog_birth_date: birth date cannot be in the future');
END;

COMMIT;

BEGIN;

INSERT INTO dog_statuses(code,name) VALUES
 ('available','Доступна'),('reserved','Забронирована'),
 ('sold','Продана'),('unavailable','Недоступна');
INSERT INTO booking_states(code,name) VALUES
 ('active','Действующая'),('completed','Завершена'),
 ('cancelled','Отменена'),('expired','Истекла');
INSERT INTO dog_genders(code,name) VALUES ('male','Кобель'),('female','Сука');

INSERT INTO breeds (breed_id,name,description) VALUES
 (1,'Лабрадор-ретривер','Учебная запись породы'),
 (2,'Немецкая овчарка','Учебная запись породы'),
 (3,'Вельш-корги-пемброк','Учебная запись породы');
INSERT INTO clients (client_id,last_name,first_name,middle_name,phone,email,address,registered_at) VALUES
 (1,'Тестов','Иван',NULL,'TEST-PHONE-001','client1@example.test','Учебный адрес 1','2026-01-10'),
 (2,'Примерова','Анна','Тестовна','TEST-PHONE-002','client2@example.test',NULL,'2026-02-15'),
 (3,'Учебный','Пётр',NULL,'TEST-PHONE-003',NULL,NULL,'2026-03-20');
INSERT INTO vaccines (vaccine_id,name) VALUES (1,'Учебная вакцина A'),(2,'Учебная вакцина B');
INSERT INTO diseases (disease_id,name) VALUES (1,'Учебный диагноз A'),(2,'Учебный диагноз B');
INSERT INTO dogs (dog_id,breed_id,tattoo,name,gender,birth_date,color,asking_price,status,description) VALUES
 (1,1,'TEST-001','Рэй','male','2025-10-01','Палевый',6500000,'available',NULL),
 (2,2,'TEST-002','Лада','female','2025-11-12','Чепрачный',7500000,'reserved',NULL),
 (3,3,'TEST-003','Тедди','male','2025-08-20','Рыже-белый',9000000,'sold',NULL),
 (4,1,NULL,'Нора','female','2026-01-05','Чёрный',NULL,'unavailable','Цена ещё не определена');
INSERT INTO pedigrees (dog_id,number,father_info,mother_info,document_url,origin_notes) VALUES
 (1,'PED-TEST-001','Учебные сведения об отце','Учебные сведения о матери',NULL,NULL),
 (3,'PED-TEST-003','Учебные сведения об отце','Учебные сведения о матери',NULL,'Демонстрационная родословная');
INSERT INTO bookings (booking_id,dog_id,client_id,created_at,expires_at,state) VALUES
 (1,2,1,'2026-10-01 10:00:00','2026-10-05 10:00:00','cancelled'),
 (2,2,2,'2026-11-01 10:00:00','2026-11-10 10:00:00','active'),
 (3,3,3,'2026-10-10 10:00:00','2026-10-20 10:00:00','completed');
INSERT INTO sales (dog_id,client_id,sold_at,final_price) VALUES (3,3,'2026-10-15',8700000);
INSERT INTO vaccine_batches (vaccine_batch_id,vaccine_id,manufactured_at) VALUES
 (1,1,'2026-01-01'),(2,1,'2026-03-01'),(3,2,'2026-02-01');
INSERT INTO vaccinations (vaccination_id,dog_id,vaccine_batch_id,administered_at,next_at) VALUES
 (1,1,1,'2026-02-01','2027-02-01'),(2,2,2,'2026-04-01','2027-04-01'),
 (3,3,3,'2026-03-01',NULL),(4,1,2,'2026-05-01',NULL);
INSERT INTO vet_exams (exam_id,dog_id,exam_date,notes) VALUES
 (1,1,'2026-02-01','Учебный осмотр с двумя диагнозами'),
 (2,2,'2026-04-01','Профилактический осмотр без диагнозов'),
 (3,4,'2026-10-20','Учебный осмотр');
INSERT INTO exam_diagnoses (exam_diagnosis_id,exam_id,disease_id,conclusion) VALUES
 (1,1,1,'Учебное заключение A'),(2,1,2,'Учебное заключение B'),(3,3,1,'Учебное заключение C');
INSERT INTO treatments (treatment_id,exam_diagnosis_id,treatment_plan) VALUES
 (1,1,'Демонстрационное назначение 1; не медицинская рекомендация'),
 (2,1,'Демонстрационное назначение 2; не медицинская рекомендация'),
 (3,3,'Демонстрационное назначение 3; не медицинская рекомендация');
COMMIT;

SELECT d.dog_id, d.name, b.name AS breed, d.asking_price / 100.0 AS asking_price_rub
FROM dogs d JOIN breeds b ON b.breed_id = d.breed_id
WHERE d.status = 'available';

SELECT d.name, e.exam_date, dis.name AS disease, ed.conclusion, t.treatment_plan
FROM dogs d JOIN vet_exams e ON e.dog_id = d.dog_id
LEFT JOIN exam_diagnoses ed ON ed.exam_id = e.exam_id
LEFT JOIN diseases dis ON dis.disease_id = ed.disease_id
LEFT JOIN treatments t ON t.exam_diagnosis_id = ed.exam_diagnosis_id
ORDER BY d.dog_id, e.exam_id, ed.exam_diagnosis_id, t.treatment_id;

SELECT d.name, v.name AS vaccine, vb.manufactured_at, va.administered_at, va.next_at
FROM vaccinations va JOIN dogs d ON d.dog_id = va.dog_id
JOIN vaccine_batches vb ON vb.vaccine_batch_id = va.vaccine_batch_id
JOIN vaccines v ON v.vaccine_id = vb.vaccine_id
ORDER BY va.vaccination_id;

SELECT d.name, c.last_name, b.created_at, b.expires_at, b.state
FROM bookings b JOIN dogs d ON d.dog_id = b.dog_id
JOIN clients c ON c.client_id = b.client_id
ORDER BY b.booking_id;

SELECT br.name, COUNT(*) AS sales_count, SUM(s.final_price) / 100.0 AS revenue_rub
FROM sales s JOIN dogs d ON d.dog_id = s.dog_id
JOIN breeds br ON br.breed_id = d.breed_id GROUP BY br.breed_id, br.name;

SELECT d.dog_id, d.status FROM dogs d LEFT JOIN sales s ON s.dog_id = d.dog_id
WHERE (d.status = 'sold' AND s.dog_id IS NULL) OR (d.status <> 'sold' AND s.dog_id IS NOT NULL);
SELECT b.booking_id FROM bookings b JOIN sales s ON s.dog_id = b.dog_id WHERE b.state = 'active';
SELECT d.dog_id FROM dogs d LEFT JOIN bookings b ON b.dog_id = d.dog_id AND b.state = 'active'
WHERE (d.status = 'reserved' AND b.booking_id IS NULL) OR (d.status <> 'reserved' AND b.booking_id IS NOT NULL);
