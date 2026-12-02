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

CREATE TABLE "dogs" (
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
  CONSTRAINT fk_pedigree_dog FOREIGN KEY (dog_id) REFERENCES "dogs" (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT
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
  CONSTRAINT fk_booking_dog FOREIGN KEY (dog_id) REFERENCES "dogs" (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_booking_client FOREIGN KEY (client_id) REFERENCES clients (client_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE sales (
  dog_id INTEGER NOT NULL,
  client_id INTEGER NOT NULL,
  sold_at TEXT NOT NULL,
  final_price INTEGER NOT NULL,
  PRIMARY KEY (dog_id),
  CONSTRAINT ck_sale_price CHECK (final_price >= 0),
  CONSTRAINT fk_sale_dog FOREIGN KEY (dog_id) REFERENCES "dogs" (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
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
  CONSTRAINT fk_vaccination_dog FOREIGN KEY (dog_id) REFERENCES "dogs" (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_vaccination_batch FOREIGN KEY (vaccine_batch_id) REFERENCES vaccine_batches (vaccine_batch_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) STRICT;

CREATE TABLE vet_exams (
  exam_id INTEGER NOT NULL,
  dog_id INTEGER NOT NULL,
  exam_date TEXT NOT NULL,
  notes TEXT NULL,
  PRIMARY KEY (exam_id),
  CONSTRAINT fk_exam_dog FOREIGN KEY (dog_id) REFERENCES "dogs" (dog_id) ON DELETE RESTRICT ON UPDATE RESTRICT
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

CREATE INDEX ix_dog_breed_status ON "dogs" (breed_id, status);
CREATE INDEX ix_dog_status ON "dogs" (status);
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
BEFORE INSERT ON "dogs"
WHEN NEW.birth_date > date('now', '+3 hours')
BEGIN
  SELECT RAISE(ABORT, 'ck_dog_birth_date: birth date cannot be in the future');
END;

CREATE TRIGGER ck_dog_birth_date_update
BEFORE UPDATE OF birth_date ON "dogs"
WHEN NEW.birth_date > date('now', '+3 hours')
BEGIN
  SELECT RAISE(ABORT, 'ck_dog_birth_date: birth date cannot be in the future');
END;

COMMIT;


BEGIN;
INSERT INTO "dog_statuses" ("code","name") VALUES ('available','Доступна');
INSERT INTO "dog_statuses" ("code","name") VALUES ('reserved','Забронирована');
INSERT INTO "dog_statuses" ("code","name") VALUES ('sold','Продана');
INSERT INTO "dog_statuses" ("code","name") VALUES ('unavailable','Недоступна');
INSERT INTO "booking_states" ("code","name") VALUES ('active','Действующая');
INSERT INTO "booking_states" ("code","name") VALUES ('cancelled','Отменена');
INSERT INTO "booking_states" ("code","name") VALUES ('completed','Завершена');
INSERT INTO "booking_states" ("code","name") VALUES ('expired','Истекла');
INSERT INTO "dog_genders" ("code","name") VALUES ('female','Сука');
INSERT INTO "dog_genders" ("code","name") VALUES ('male','Кобель');
INSERT INTO "breeds" ("breed_id","name","description") VALUES (1,'Лабрадор-ретривер','Учебная запись породы');
INSERT INTO "breeds" ("breed_id","name","description") VALUES (2,'Немецкая овчарка','Учебная запись породы');
INSERT INTO "breeds" ("breed_id","name","description") VALUES (3,'Вельш-корги-пемброк','Учебная запись породы');
INSERT INTO "breeds" ("breed_id","name","description") VALUES (4,'Бигль','Вымышленная племенная линия питомника');
INSERT INTO "breeds" ("breed_id","name","description") VALUES (5,'Пудель','Вымышленная племенная линия питомника');
INSERT INTO "breeds" ("breed_id","name","description") VALUES (6,'Самоед','Вымышленная племенная линия питомника');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (1,'Тестов','Иван',NULL,'TEST-PHONE-001','client1@example.test','Учебный адрес 1','2026-01-10');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (2,'Примерова','Анна','Тестовна','TEST-PHONE-002','client2@example.test',NULL,'2026-02-15');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (3,'Учебный','Пётр',NULL,'TEST-PHONE-003',NULL,NULL,'2026-03-20');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (4,'Соколова','Мария',NULL,'TEST-PHONE-4','client4@example.test','Вымышленный город, Учебная улица, дом 1','2026-04-01');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (5,'Волков','Алексей',NULL,'TEST-PHONE-5','client5@example.test','Вымышленный город, Учебная улица, дом 2','2026-04-01');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (6,'Морозова','Елена',NULL,'TEST-PHONE-6','client6@example.test','Вымышленный город, Учебная улица, дом 3','2026-04-01');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (7,'Орлов','Денис',NULL,'TEST-PHONE-7','client7@example.test','Вымышленный город, Учебная улица, дом 4','2026-04-01');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (8,'Белова','Ольга',NULL,'TEST-PHONE-8','client8@example.test','Вымышленный город, Учебная улица, дом 5','2026-04-01');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (9,'Лебедев','Михаил',NULL,'TEST-PHONE-9','client9@example.test','Вымышленный город, Учебная улица, дом 6','2026-04-01');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (10,'Крылова','Софья',NULL,'TEST-PHONE-10','client10@example.test','Вымышленный город, Учебная улица, дом 7','2026-04-01');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (11,'Зайцев','Артём',NULL,'TEST-PHONE-11','client11@example.test','Вымышленный город, Учебная улица, дом 8','2026-04-01');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (12,'Романова','Вера',NULL,'TEST-PHONE-12','client12@example.test','Вымышленный город, Учебная улица, дом 9','2026-04-01');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (13,'Павлов','Никита',NULL,'TEST-PHONE-13','client13@example.test','Вымышленный город, Учебная улица, дом 10','2026-04-01');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (14,'Фролова','Дарья',NULL,'TEST-PHONE-14','client14@example.test','Вымышленный город, Учебная улица, дом 11','2026-04-01');
INSERT INTO "clients" ("client_id","last_name","first_name","middle_name","phone","email","address","registered_at") VALUES (15,'Кузнецов','Максим',NULL,'TEST-PHONE-15','client15@example.test','Вымышленный город, Учебная улица, дом 12','2026-04-01');
INSERT INTO "vaccines" ("vaccine_id","name") VALUES (1,'Учебная вакцина A');
INSERT INTO "vaccines" ("vaccine_id","name") VALUES (2,'Учебная вакцина B');
INSERT INTO "diseases" ("disease_id","name") VALUES (1,'Учебный диагноз A');
INSERT INTO "diseases" ("disease_id","name") VALUES (2,'Учебный диагноз B');
INSERT INTO "diseases" ("disease_id","name") VALUES (3,'Раздражение кожи (учебный случай)');
INSERT INTO "diseases" ("disease_id","name") VALUES (4,'Расстройство пищеварения (учебный случай)');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (1,1,'TEST-001','Рэй','male','2025-10-01','Палевый',6500000,'available','Любит плавать и приносить игрушки.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (2,2,'TEST-002','Лада','female','2025-11-12','Чепрачный',7500000,'reserved','Готовится к переезду к клиенту после окончания брони.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (3,3,'TEST-003','Тедди','male','2025-08-20','Рыже-белый',9000000,'sold','После продажи получает хорошие отзывы от владельца.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (4,1,NULL,'Нора','female','2026-01-05','Чёрный',NULL,'unavailable','Временно недоступна до завершения наблюдения.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (5,1,'TEST-005','Бруно','male','2026-02-01','Шоколадный',7000000,'available','Занимается поиском предметов на прогулке.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (6,2,'TEST-006','Грета','female','2026-01-20','Чепрачный',8000000,'available','Уверенно проходит полосу простых препятствий.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (7,3,'TEST-007','Арчи','male','2026-02-15','Рыже-белый',9500000,'available','Общителен с посетителями питомника.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (8,1,'TEST-008','Белла','female','2025-09-10','Палевый',6800000,'sold','Переехала к постоянному клиенту питомника.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (9,2,'TEST-009','Рекс','male','2025-08-11','Чёрный',8200000,'sold','Живёт за городом и много гуляет.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (10,3,'TEST-010','Луна','female','2026-03-01','Рыже-белый',10000000,'reserved','Забронирована для семьи с опытом содержания собак.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (11,1,'TEST-11','Оскар','male','2025-01-15','Палевый',5500000,'sold','Первым освоил поиск игрушек; готовится к занятиям по поисковой работе.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (12,2,'TEST-12','Марта','female','2025-02-15','Чепрачный',5750000,'sold','Спокойно сопровождает человека в поездках; любит наблюдать за птицами.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (13,3,'TEST-13','Бакс','male','2025-03-15','Рыже-белый',6000000,'sold','Участвовал в учебной выставке и получил описание экстерьера.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (14,4,'TEST-14','Ася','female','2025-04-15','Триколор',6250000,'sold','Выросла с двумя сёстрами; быстро привыкла к прогулкам на поводке.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (15,5,'TEST-15','Фокс','male','2025-05-15','Абрикосовый',6500000,'sold','Любит следовые игры; будущий владелец планирует походы.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (16,6,'TEST-16','Дина','female','2025-06-15','Белый',6750000,'sold','Привыкла к грумингу и осмотрам; предпочитает спокойные занятия.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (17,1,'TEST-17','Снежок','male','2025-01-15','Палевый',7000000,'reserved','Родился самым крупным в помёте; любит снег и длинные прогулки.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (18,2,'TEST-18','Умка','female','2025-02-15','Чепрачный',7250000,'reserved','Осторожна с незнакомцами; проходит постепенную социализацию.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (19,3,'TEST-19','Персик','male','2025-03-15','Рыже-белый',7500000,'reserved','Очень общителен; успешно освоил команды ожидания и подзыва.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (20,4,'TEST-20','Молли','female','2025-04-15','Триколор',7750000,'reserved','Выросла в домашней группе; спокойно относится к бытовым звукам.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (21,5,'TEST-21','Джек','male','2025-05-15','Абрикосовый',8000000,'available','Любит апортировку; переехал к семье, увлекающейся прогулками.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (22,6,'TEST-22','Ника','female','2025-06-15','Белый',8250000,'unavailable','Осталась в питомнике для наблюдения после смены корма.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (23,1,'TEST-23','Туман','male','2025-01-15','Палевый',8500000,'available','Хорошо переносит дорогу; прошёл знакомство с выставочным рингом.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (24,2,'TEST-24','Ириска','female','2025-02-15','Чепрачный',8750000,'available','Играет с мячом и уверенно выполняет простые команды.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (25,3,'TEST-25','Барни','male','2025-03-15','Рыже-белый',9000000,'available','Клиент отменил бронь из-за переезда; снова ищет хозяина.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (26,4,'TEST-26','Злата','female','2025-04-15','Триколор',9250000,'available','Прошла повторный осмотр после небольшого раздражения кожи.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (27,5,'TEST-27','Тоша','male','2025-05-15','Абрикосовый',9500000,'available','Самый любопытный в помёте; осваивает игрушки-головоломки.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (28,6,'TEST-28','Альма','female','2025-06-15','Белый',9750000,'available','Предпочитает компанию людей; подбирается семья без других собак.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (29,1,'TEST-29','Север','male','2025-01-15','Палевый',10000000,'available','Спокоен на прогулках; готовится к переезду за город.');
INSERT INTO "dogs" ("dog_id","breed_id","tattoo","name","gender","birth_date","color","asking_price","status","description") VALUES (30,2,'TEST-30','Искра','female','2025-02-15','Чепрачный',10250000,'available','Быстро учится; владелец планирует занятия послушанием.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (1,'PED-TEST-001','Учебные сведения об отце','Учебные сведения о матери',NULL,NULL);
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (2,'PED-FICTION-2','Граф Лесной Страж','Адель Лесной Страж',NULL,'Вымышленная родословная. Помёт 1, карточка щенка 2. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (3,'PED-TEST-003','Учебные сведения об отце','Учебные сведения о матери',NULL,'Демонстрационная родословная');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (4,'PED-FICTION-4','Атлас Солнечной Долины','Лилия Солнечной Долины',NULL,'Вымышленная родословная. Помёт 2, карточка щенка 4. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (5,'PED-FICTION-5','Атлас Солнечной Долины','Лилия Солнечной Долины',NULL,'Вымышленная родословная. Помёт 2, карточка щенка 5. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (6,'PED-FICTION-6','Граф Лесной Страж','Адель Лесной Страж',NULL,'Вымышленная родословная. Помёт 2, карточка щенка 6. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (7,'PED-FICTION-7','Честер Рыжий Хвост','Пенни Рыжий Хвост',NULL,'Вымышленная родословная. Помёт 3, карточка щенка 7. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (8,'PED-FICTION-8','Атлас Солнечной Долины','Лилия Солнечной Долины',NULL,'Вымышленная родословная. Помёт 3, карточка щенка 8. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (9,'PED-FICTION-9','Граф Лесной Страж','Адель Лесной Страж',NULL,'Вымышленная родословная. Помёт 3, карточка щенка 9. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (10,'PED-FICTION-10','Честер Рыжий Хвост','Пенни Рыжий Хвост',NULL,'Вымышленная родословная. Помёт 4, карточка щенка 10. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (11,'PED-FICTION-11','Атлас Солнечной Долины','Лилия Солнечной Долины',NULL,'Вымышленная родословная. Помёт 4, карточка щенка 11. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (12,'PED-FICTION-12','Граф Лесной Страж','Адель Лесной Страж',NULL,'Вымышленная родословная. Помёт 4, карточка щенка 12. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (13,'PED-FICTION-13','Честер Рыжий Хвост','Пенни Рыжий Хвост',NULL,'Вымышленная родословная. Помёт 5, карточка щенка 13. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (14,'PED-FICTION-14','Шерлок Лесная Тропа','Дейзи Лесная Тропа',NULL,'Вымышленная родословная. Помёт 5, карточка щенка 14. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (15,'PED-FICTION-15','Феликс Бархатный Завиток','Элли Бархатный Завиток',NULL,'Вымышленная родословная. Помёт 5, карточка щенка 15. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (16,'PED-FICTION-16','Буран Северный Свет','Аврора Северный Свет',NULL,'Вымышленная родословная. Помёт 6, карточка щенка 16. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (17,'PED-FICTION-17','Атлас Солнечной Долины','Лилия Солнечной Долины',NULL,'Вымышленная родословная. Помёт 6, карточка щенка 17. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (18,'PED-FICTION-18','Граф Лесной Страж','Адель Лесной Страж',NULL,'Вымышленная родословная. Помёт 6, карточка щенка 18. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (19,'PED-FICTION-19','Честер Рыжий Хвост','Пенни Рыжий Хвост',NULL,'Вымышленная родословная. Помёт 7, карточка щенка 19. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (20,'PED-FICTION-20','Шерлок Лесная Тропа','Дейзи Лесная Тропа',NULL,'Вымышленная родословная. Помёт 7, карточка щенка 20. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (21,'PED-FICTION-21','Феликс Бархатный Завиток','Элли Бархатный Завиток',NULL,'Вымышленная родословная. Помёт 7, карточка щенка 21. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (22,'PED-FICTION-22','Буран Северный Свет','Аврора Северный Свет',NULL,'Вымышленная родословная. Помёт 8, карточка щенка 22. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (23,'PED-FICTION-23','Атлас Солнечной Долины','Лилия Солнечной Долины',NULL,'Вымышленная родословная. Помёт 8, карточка щенка 23. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (24,'PED-FICTION-24','Граф Лесной Страж','Адель Лесной Страж',NULL,'Вымышленная родословная. Помёт 8, карточка щенка 24. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (25,'PED-FICTION-25','Честер Рыжий Хвост','Пенни Рыжий Хвост',NULL,'Вымышленная родословная. Помёт 9, карточка щенка 25. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (26,'PED-FICTION-26','Шерлок Лесная Тропа','Дейзи Лесная Тропа',NULL,'Вымышленная родословная. Помёт 9, карточка щенка 26. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (27,'PED-FICTION-27','Феликс Бархатный Завиток','Элли Бархатный Завиток',NULL,'Вымышленная родословная. Помёт 9, карточка щенка 27. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (28,'PED-FICTION-28','Буран Северный Свет','Аврора Северный Свет',NULL,'Вымышленная родословная. Помёт 10, карточка щенка 28. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (29,'PED-FICTION-29','Атлас Солнечной Долины','Лилия Солнечной Долины',NULL,'Вымышленная родословная. Помёт 10, карточка щенка 29. Документы проверены в учебном сценарии.');
INSERT INTO "pedigrees" ("dog_id","number","father_info","mother_info","document_url","origin_notes") VALUES (30,'PED-FICTION-30','Граф Лесной Страж','Адель Лесной Страж',NULL,'Вымышленная родословная. Помёт 10, карточка щенка 30. Документы проверены в учебном сценарии.');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (1,2,1,'2026-10-01 10:00:00','2026-10-05 10:00:00','cancelled');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (2,2,2,'2026-11-01 10:00:00','2026-11-10 10:00:00','active');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (3,3,3,'2026-10-10 10:00:00','2026-10-20 10:00:00','completed');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (4,10,1,'2026-11-05 09:00:00','2026-11-15 09:00:00','active');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (11,11,4,'2026-08-01 10:00:00','2026-08-20 10:00:00','completed');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (12,12,5,'2026-08-01 10:00:00','2026-08-20 10:00:00','completed');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (13,13,6,'2026-08-01 10:00:00','2026-08-20 10:00:00','completed');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (14,14,7,'2026-08-01 10:00:00','2026-08-20 10:00:00','completed');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (15,15,8,'2026-08-01 10:00:00','2026-08-20 10:00:00','completed');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (16,16,9,'2026-08-01 10:00:00','2026-08-20 10:00:00','completed');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (17,17,10,'2026-11-07 10:00:00','2026-11-25 10:00:00','active');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (18,18,11,'2026-11-07 10:00:00','2026-11-25 10:00:00','active');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (19,19,12,'2026-11-07 10:00:00','2026-11-25 10:00:00','active');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (20,20,13,'2026-11-07 10:00:00','2026-11-25 10:00:00','active');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (40,25,14,'2026-09-01 10:00:00','2026-09-10 10:00:00','cancelled');
INSERT INTO "bookings" ("booking_id","dog_id","client_id","created_at","expires_at","state") VALUES (41,29,15,'2026-09-10 10:00:00','2026-09-15 10:00:00','expired');
INSERT INTO "sales" ("dog_id","client_id","sold_at","final_price") VALUES (3,3,'2026-10-15',8700000);
INSERT INTO "sales" ("dog_id","client_id","sold_at","final_price") VALUES (8,3,'2026-10-25',6600000);
INSERT INTO "sales" ("dog_id","client_id","sold_at","final_price") VALUES (9,2,'2026-11-02',8000000);
INSERT INTO "sales" ("dog_id","client_id","sold_at","final_price") VALUES (11,4,'2026-08-10',5300000);
INSERT INTO "sales" ("dog_id","client_id","sold_at","final_price") VALUES (12,5,'2026-08-11',5550000);
INSERT INTO "sales" ("dog_id","client_id","sold_at","final_price") VALUES (13,6,'2026-08-12',5800000);
INSERT INTO "sales" ("dog_id","client_id","sold_at","final_price") VALUES (14,7,'2026-08-13',6050000);
INSERT INTO "sales" ("dog_id","client_id","sold_at","final_price") VALUES (15,8,'2026-08-14',6300000);
INSERT INTO "sales" ("dog_id","client_id","sold_at","final_price") VALUES (16,9,'2026-08-15',6550000);
INSERT INTO "vaccine_batches" ("vaccine_batch_id","vaccine_id","manufactured_at") VALUES (1,1,'2026-01-01');
INSERT INTO "vaccine_batches" ("vaccine_batch_id","vaccine_id","manufactured_at") VALUES (2,1,'2026-03-01');
INSERT INTO "vaccine_batches" ("vaccine_batch_id","vaccine_id","manufactured_at") VALUES (3,2,'2026-02-01');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (1,1,1,'2026-02-01','2027-02-01');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (2,2,2,'2026-04-01','2027-04-01');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (3,3,3,'2026-03-01',NULL);
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (4,1,2,'2026-05-01',NULL);
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (101,1,2,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (102,2,3,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (103,3,1,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (105,5,3,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (106,6,1,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (107,7,2,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (108,8,3,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (109,9,1,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (110,10,2,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (111,11,3,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (112,12,1,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (113,13,2,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (114,14,3,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (115,15,1,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (116,16,2,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (117,17,3,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (118,18,1,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (119,19,2,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (120,20,3,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (121,21,1,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (122,22,2,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (123,23,3,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (124,24,1,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (125,25,2,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (126,26,3,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (127,27,1,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (128,28,2,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (129,29,3,'2026-07-05','2027-07-05');
INSERT INTO "vaccinations" ("vaccination_id","dog_id","vaccine_batch_id","administered_at","next_at") VALUES (130,30,1,'2026-07-05','2027-07-05');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (1,1,'2026-02-01','Учебный осмотр с двумя диагнозами');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (2,2,'2026-04-01','Профилактический осмотр без диагнозов');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (3,4,'2026-10-20','Учебный осмотр');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (101,1,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (102,2,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (103,3,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (104,4,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (105,5,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (106,6,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (107,7,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (108,8,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (109,9,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (110,10,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (111,11,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (112,12,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (113,13,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (114,14,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (115,15,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (116,16,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (117,17,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (118,18,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (119,19,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (120,20,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (121,21,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (122,22,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (123,23,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (124,24,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (125,25,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (126,26,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (127,27,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (128,28,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (129,29,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (130,30,'2026-07-01','Плановый осмотр: контроль веса, кожи и общего состояния.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (203,3,'2026-07-20','Повторный осмотр: жалобы больше не отмечаются, наблюдение завершено.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (206,6,'2026-07-20','Повторный осмотр: жалобы больше не отмечаются, наблюдение завершено.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (209,9,'2026-07-20','Повторный осмотр: жалобы больше не отмечаются, наблюдение завершено.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (212,12,'2026-07-20','Повторный осмотр: жалобы больше не отмечаются, наблюдение завершено.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (215,15,'2026-07-20','Повторный осмотр: жалобы больше не отмечаются, наблюдение завершено.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (218,18,'2026-07-20','Повторный осмотр: жалобы больше не отмечаются, наблюдение завершено.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (221,21,'2026-07-20','Повторный осмотр: жалобы больше не отмечаются, наблюдение завершено.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (224,24,'2026-07-20','Повторный осмотр: жалобы больше не отмечаются, наблюдение завершено.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (227,27,'2026-07-20','Повторный осмотр: жалобы больше не отмечаются, наблюдение завершено.');
INSERT INTO "vet_exams" ("exam_id","dog_id","exam_date","notes") VALUES (230,30,'2026-07-20','Повторный осмотр: жалобы больше не отмечаются, наблюдение завершено.');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (1,1,1,'Учебное заключение A');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (2,1,2,'Учебное заключение B');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (3,3,1,'Учебное заключение C');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (103,103,3,'Вымышленный эпизод, отмечен на плановом осмотре.');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (106,106,4,'Вымышленный эпизод, отмечен на плановом осмотре.');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (109,109,3,'Вымышленный эпизод, отмечен на плановом осмотре.');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (112,112,4,'Вымышленный эпизод, отмечен на плановом осмотре.');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (115,115,3,'Вымышленный эпизод, отмечен на плановом осмотре.');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (118,118,4,'Вымышленный эпизод, отмечен на плановом осмотре.');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (121,121,3,'Вымышленный эпизод, отмечен на плановом осмотре.');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (124,124,4,'Вымышленный эпизод, отмечен на плановом осмотре.');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (127,127,3,'Вымышленный эпизод, отмечен на плановом осмотре.');
INSERT INTO "exam_diagnoses" ("exam_diagnosis_id","exam_id","disease_id","conclusion") VALUES (130,130,4,'Вымышленный эпизод, отмечен на плановом осмотре.');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (1,1,'Демонстрационное назначение 1; не медицинская рекомендация');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (2,1,'Демонстрационное назначение 2; не медицинская рекомендация');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (3,3,'Демонстрационное назначение 3; не медицинская рекомендация');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (103,103,'Учебная запись: наблюдение по назначению ветеринара и повторный осмотр; не медицинская рекомендация.');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (106,106,'Учебная запись: наблюдение по назначению ветеринара и повторный осмотр; не медицинская рекомендация.');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (109,109,'Учебная запись: наблюдение по назначению ветеринара и повторный осмотр; не медицинская рекомендация.');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (112,112,'Учебная запись: наблюдение по назначению ветеринара и повторный осмотр; не медицинская рекомендация.');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (115,115,'Учебная запись: наблюдение по назначению ветеринара и повторный осмотр; не медицинская рекомендация.');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (118,118,'Учебная запись: наблюдение по назначению ветеринара и повторный осмотр; не медицинская рекомендация.');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (121,121,'Учебная запись: наблюдение по назначению ветеринара и повторный осмотр; не медицинская рекомендация.');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (124,124,'Учебная запись: наблюдение по назначению ветеринара и повторный осмотр; не медицинская рекомендация.');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (127,127,'Учебная запись: наблюдение по назначению ветеринара и повторный осмотр; не медицинская рекомендация.');
INSERT INTO "treatments" ("treatment_id","exam_diagnosis_id","treatment_plan") VALUES (130,130,'Учебная запись: наблюдение по назначению ветеринара и повторный осмотр; не медицинская рекомендация.');
COMMIT;
