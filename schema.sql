-- SQLite >= 3.37.0. Run ONCE against an empty database.
-- Prices are INTEGER kopecks; dates use ISO 8601 TEXT.
PRAGMA foreign_keys = ON;
BEGIN;

CREATE TABLE breed (
  breed_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  description TEXT NULL,
  PRIMARY KEY (breed_id),
  CONSTRAINT uq_breed_name UNIQUE (name)
) STRICT;

CREATE TABLE client (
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

CREATE TABLE vaccine (
  vaccine_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  PRIMARY KEY (vaccine_id)
) STRICT;

CREATE TABLE disease (
  disease_id INTEGER NOT NULL,
  name TEXT NOT NULL,
  PRIMARY KEY (disease_id),
  CONSTRAINT uq_disease_name UNIQUE (name)
) STRICT;

CREATE TABLE dog (
  dog_id INTEGER NOT NULL,
  breed_id INTEGER NOT NULL,
  tattoo TEXT NULL,
  name TEXT NOT NULL,
  gender TEXT NOT NULL CHECK (gender IN ('male','female')),
  birth_date TEXT NOT NULL,
  color TEXT NOT NULL,
  asking_price INTEGER NULL,
  status TEXT NOT NULL DEFAULT 'available' CHECK (status IN ('available','reserved','sold','unavailable')),
  description TEXT NULL,
  PRIMARY KEY (dog_id),
  CONSTRAINT uq_dog_tattoo UNIQUE (tattoo),
  CONSTRAINT ck_dog_price CHECK (asking_price IS NULL OR asking_price >= 0),
  CONSTRAINT fk_dog_breed FOREIGN KEY (breed_id) REFERENCES breed (breed_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE pedigree (
  dog_id INTEGER NOT NULL,
  number TEXT NOT NULL,
  father_info TEXT NULL,
  mother_info TEXT NULL,
  document_url TEXT NULL,
  origin_notes TEXT NULL,
  PRIMARY KEY (dog_id),
  CONSTRAINT uq_pedigree_number UNIQUE (number),
  CONSTRAINT fk_pedigree_dog FOREIGN KEY (dog_id) REFERENCES dog (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE booking (
  booking_id INTEGER NOT NULL,
  dog_id INTEGER NOT NULL,
  client_id INTEGER NOT NULL,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at TEXT NOT NULL,
  state TEXT NOT NULL DEFAULT 'active' CHECK (state IN ('active','completed','cancelled','expired')),
  active_dog_id INTEGER GENERATED ALWAYS AS (CASE WHEN state = 'active' THEN dog_id ELSE NULL END) STORED,
  PRIMARY KEY (booking_id),
  CONSTRAINT uq_booking_active_dog UNIQUE (active_dog_id),
  CONSTRAINT ck_booking_dates CHECK (expires_at > created_at),
  CONSTRAINT fk_booking_dog FOREIGN KEY (dog_id) REFERENCES dog (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_booking_client FOREIGN KEY (client_id) REFERENCES client (client_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE sale (
  dog_id INTEGER NOT NULL,
  client_id INTEGER NOT NULL,
  sold_at TEXT NOT NULL,
  final_price INTEGER NOT NULL,
  PRIMARY KEY (dog_id),
  CONSTRAINT ck_sale_price CHECK (final_price >= 0),
  CONSTRAINT fk_sale_dog FOREIGN KEY (dog_id) REFERENCES dog (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_sale_client FOREIGN KEY (client_id) REFERENCES client (client_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE vaccine_batch (
  vaccine_batch_id INTEGER NOT NULL,
  vaccine_id INTEGER NOT NULL,
  manufactured_at TEXT NOT NULL,
  PRIMARY KEY (vaccine_batch_id),
  CONSTRAINT fk_batch_vaccine FOREIGN KEY (vaccine_id) REFERENCES vaccine (vaccine_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE vaccination (
  vaccination_id INTEGER NOT NULL,
  dog_id INTEGER NOT NULL,
  vaccine_batch_id INTEGER NOT NULL,
  administered_at TEXT NOT NULL,
  next_at TEXT NULL,
  PRIMARY KEY (vaccination_id),
  CONSTRAINT ck_vaccination_dates CHECK (next_at IS NULL OR next_at >= administered_at),
  CONSTRAINT fk_vaccination_dog FOREIGN KEY (dog_id) REFERENCES dog (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_vaccination_batch FOREIGN KEY (vaccine_batch_id) REFERENCES vaccine_batch (vaccine_batch_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE vet_exam (
  exam_id INTEGER NOT NULL,
  dog_id INTEGER NOT NULL,
  exam_date TEXT NOT NULL,
  notes TEXT NULL,
  PRIMARY KEY (exam_id),
  CONSTRAINT fk_exam_dog FOREIGN KEY (dog_id) REFERENCES dog (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE exam_diagnosis (
  exam_diagnosis_id INTEGER NOT NULL,
  exam_id INTEGER NOT NULL,
  disease_id INTEGER NOT NULL,
  conclusion TEXT NULL,
  PRIMARY KEY (exam_diagnosis_id),
  CONSTRAINT uq_exam_disease UNIQUE (exam_id, disease_id),
  CONSTRAINT fk_diagnosis_exam FOREIGN KEY (exam_id) REFERENCES vet_exam (exam_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_diagnosis_disease FOREIGN KEY (disease_id) REFERENCES disease (disease_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE treatment (
  treatment_id INTEGER NOT NULL,
  exam_diagnosis_id INTEGER NOT NULL,
  treatment_plan TEXT NOT NULL,
  PRIMARY KEY (treatment_id),
  CONSTRAINT fk_treatment_diagnosis FOREIGN KEY (exam_diagnosis_id) REFERENCES exam_diagnosis (exam_diagnosis_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE INDEX ix_dog_breed_status ON dog (breed_id, status);
CREATE INDEX ix_dog_status ON dog (status);
CREATE INDEX ix_booking_dog ON booking (dog_id);
CREATE INDEX ix_booking_client ON booking (client_id);
CREATE INDEX ix_booking_state_expiry ON booking (state, expires_at);
CREATE INDEX ix_sale_client ON sale (client_id);
CREATE INDEX ix_sale_date ON sale (sold_at);
CREATE INDEX ix_batch_vaccine ON vaccine_batch (vaccine_id);
CREATE INDEX ix_vaccination_dog_date ON vaccination (dog_id, administered_at);
CREATE INDEX ix_vaccination_batch ON vaccination (vaccine_batch_id);
CREATE INDEX ix_vaccination_next ON vaccination (next_at);
CREATE INDEX ix_exam_dog_date ON vet_exam (dog_id, exam_date);
CREATE INDEX ix_diagnosis_disease ON exam_diagnosis (disease_id);
CREATE INDEX ix_treatment_diagnosis ON treatment (exam_diagnosis_id);

COMMIT;
