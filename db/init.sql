-- =====================================================================
--  Airport Dispatch Service Database
--  Проєктування бази даних для інформаційного забезпечення
--  діяльності диспетчерської служби аеропорту
--
--  СУБД: MySQL 8.0
--  Нормалізація: 3NF
-- =====================================================================

SET NAMES utf8mb4;
SET CHARACTER SET utf8mb4;

CREATE DATABASE IF NOT EXISTS airport_dispatch
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE airport_dispatch;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS dispatcher_log;
DROP TABLE IF EXISTS booking;
DROP TABLE IF EXISTS flight_crew;
DROP TABLE IF EXISTS flight;
DROP TABLE IF EXISTS weather;
DROP TABLE IF EXISTS passenger;
DROP TABLE IF EXISTS crew;
DROP TABLE IF EXISTS dispatcher;
DROP TABLE IF EXISTS gate;
DROP TABLE IF EXISTS runway;
DROP TABLE IF EXISTS aircraft;
DROP TABLE IF EXISTS airline;
DROP TABLE IF EXISTS airport;
SET FOREIGN_KEY_CHECKS = 1;

-- -----------------------------------------------------
-- Довідник авіакомпаній
-- -----------------------------------------------------
CREATE TABLE airline (
    airline_id    INT AUTO_INCREMENT PRIMARY KEY,
    name          VARCHAR(100)  NOT NULL,
    iata_code     CHAR(2)       NOT NULL UNIQUE,
    icao_code     CHAR(3)       NOT NULL UNIQUE,
    country       VARCHAR(80)   NOT NULL,
    headquarters  VARCHAR(120),
    founded_year  SMALLINT,
    CONSTRAINT chk_airline_year CHECK (founded_year BETWEEN 1900 AND 2100)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Довідник аеропортів
-- -----------------------------------------------------
CREATE TABLE airport (
    airport_id INT AUTO_INCREMENT PRIMARY KEY,
    iata_code  CHAR(3)       NOT NULL UNIQUE,
    icao_code  CHAR(4)       NOT NULL UNIQUE,
    name       VARCHAR(150)  NOT NULL,
    city       VARCHAR(80)   NOT NULL,
    country    VARCHAR(80)   NOT NULL,
    timezone   VARCHAR(40)   NOT NULL DEFAULT 'Europe/Kyiv'
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Повітряні судна
-- -----------------------------------------------------
CREATE TABLE aircraft (
    aircraft_id    INT AUTO_INCREMENT PRIMARY KEY,
    registration   VARCHAR(10)   NOT NULL UNIQUE,
    model          VARCHAR(60)   NOT NULL,
    manufacturer   VARCHAR(60)   NOT NULL,
    airline_id     INT           NOT NULL,
    seats_total    SMALLINT      NOT NULL,
    max_range_km   INT           NOT NULL,
    status         ENUM('active','maintenance','grounded','retired')
                   NOT NULL DEFAULT 'active',
    year_built     SMALLINT,
    CONSTRAINT fk_aircraft_airline
        FOREIGN KEY (airline_id) REFERENCES airline(airline_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT chk_aircraft_seats CHECK (seats_total > 0),
    INDEX idx_aircraft_airline (airline_id),
    INDEX idx_aircraft_status  (status)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Злітно-посадкові смуги
-- -----------------------------------------------------
CREATE TABLE runway (
    runway_id   INT AUTO_INCREMENT PRIMARY KEY,
    designation VARCHAR(6)   NOT NULL UNIQUE,
    length_m    SMALLINT     NOT NULL,
    width_m     SMALLINT     NOT NULL,
    surface     ENUM('asphalt','concrete','gravel') NOT NULL DEFAULT 'concrete',
    status      ENUM('operational','maintenance','closed')
                NOT NULL DEFAULT 'operational',
    CONSTRAINT chk_runway_length CHECK (length_m BETWEEN 500 AND 5500)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Гейти (виходи на посадку)
-- -----------------------------------------------------
CREATE TABLE gate (
    gate_id  INT AUTO_INCREMENT PRIMARY KEY,
    terminal CHAR(1)      NOT NULL,
    number   VARCHAR(4)   NOT NULL,
    status   ENUM('free','occupied','closed') NOT NULL DEFAULT 'free',
    UNIQUE KEY uq_gate (terminal, number)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Диспетчери
-- -----------------------------------------------------
CREATE TABLE dispatcher (
    dispatcher_id  INT AUTO_INCREMENT PRIMARY KEY,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    license_number VARCHAR(20)  NOT NULL UNIQUE,
    specialization ENUM('ground','tower','approach','radar')
                   NOT NULL DEFAULT 'ground',
    shift          ENUM('day','evening','night') NOT NULL,
    hired_at       DATE         NOT NULL,
    INDEX idx_dispatcher_shift (shift)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Екіпаж
-- -----------------------------------------------------
CREATE TABLE crew (
    crew_id        INT AUTO_INCREMENT PRIMARY KEY,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    role           ENUM('captain','first_officer','flight_attendant','engineer')
                   NOT NULL,
    license_number VARCHAR(20)  NOT NULL UNIQUE,
    airline_id     INT          NOT NULL,
    CONSTRAINT fk_crew_airline
        FOREIGN KEY (airline_id) REFERENCES airline(airline_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_crew_role (role)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Пасажири
-- -----------------------------------------------------
CREATE TABLE passenger (
    passenger_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name   VARCHAR(50)  NOT NULL,
    last_name    VARCHAR(50)  NOT NULL,
    passport_no  VARCHAR(20)  NOT NULL UNIQUE,
    birth_date   DATE         NOT NULL,
    citizenship  VARCHAR(80)  NOT NULL
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Рейси
-- -----------------------------------------------------
CREATE TABLE flight (
    flight_id           INT AUTO_INCREMENT PRIMARY KEY,
    flight_number       VARCHAR(10) NOT NULL,
    aircraft_id         INT         NOT NULL,
    departure_airport_id INT        NOT NULL,
    arrival_airport_id   INT        NOT NULL,
    scheduled_departure DATETIME    NOT NULL,
    scheduled_arrival   DATETIME    NOT NULL,
    actual_departure    DATETIME,
    actual_arrival      DATETIME,
    gate_id             INT,
    runway_id           INT,
    dispatcher_id       INT,
    status              ENUM('scheduled','boarding','departed','in_air',
                             'landed','cancelled','delayed')
                        NOT NULL DEFAULT 'scheduled',
    CONSTRAINT fk_flight_aircraft
        FOREIGN KEY (aircraft_id)         REFERENCES aircraft(aircraft_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_flight_dep_airport
        FOREIGN KEY (departure_airport_id) REFERENCES airport(airport_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_flight_arr_airport
        FOREIGN KEY (arrival_airport_id)   REFERENCES airport(airport_id)
        ON DELETE RESTRICT,
    CONSTRAINT fk_flight_gate
        FOREIGN KEY (gate_id)             REFERENCES gate(gate_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_flight_runway
        FOREIGN KEY (runway_id)           REFERENCES runway(runway_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_flight_dispatcher
        FOREIGN KEY (dispatcher_id)       REFERENCES dispatcher(dispatcher_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT chk_flight_endpoints CHECK (departure_airport_id <> arrival_airport_id),
    CONSTRAINT chk_flight_times     CHECK (scheduled_arrival > scheduled_departure),
    INDEX idx_flight_number  (flight_number),
    INDEX idx_flight_dep     (scheduled_departure),
    INDEX idx_flight_status  (status)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Призначення екіпажу на рейс (M:N)
-- -----------------------------------------------------
CREATE TABLE flight_crew (
    flight_id INT NOT NULL,
    crew_id   INT NOT NULL,
    PRIMARY KEY (flight_id, crew_id),
    CONSTRAINT fk_fc_flight FOREIGN KEY (flight_id) REFERENCES flight(flight_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_fc_crew   FOREIGN KEY (crew_id)   REFERENCES crew(crew_id)
        ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Бронювання квитків
-- -----------------------------------------------------
CREATE TABLE booking (
    booking_id   INT AUTO_INCREMENT PRIMARY KEY,
    flight_id    INT          NOT NULL,
    passenger_id INT          NOT NULL,
    seat         VARCHAR(4)   NOT NULL,
    price        DECIMAL(10,2) NOT NULL,
    booked_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    class        ENUM('economy','business','first') NOT NULL DEFAULT 'economy',
    CONSTRAINT fk_booking_flight    FOREIGN KEY (flight_id)    REFERENCES flight(flight_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_booking_passenger FOREIGN KEY (passenger_id) REFERENCES passenger(passenger_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    UNIQUE KEY uq_booking_seat (flight_id, seat),
    CONSTRAINT chk_booking_price CHECK (price >= 0)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Метеорологічні умови
-- -----------------------------------------------------
CREATE TABLE weather (
    weather_id  INT AUTO_INCREMENT PRIMARY KEY,
    airport_id  INT          NOT NULL,
    observed_at DATETIME     NOT NULL,
    temp_c      DECIMAL(4,1) NOT NULL,
    wind_speed  DECIMAL(5,1) NOT NULL,
    wind_dir    SMALLINT     NOT NULL,
    visibility_m INT         NOT NULL,
    conditions  ENUM('clear','cloudy','rain','snow','fog','storm')
                NOT NULL DEFAULT 'clear',
    CONSTRAINT fk_weather_airport FOREIGN KEY (airport_id)
        REFERENCES airport(airport_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT chk_weather_wind CHECK (wind_dir BETWEEN 0 AND 360),
    INDEX idx_weather_time (airport_id, observed_at)
) ENGINE=InnoDB;

-- -----------------------------------------------------
-- Журнал дій диспетчерів
-- -----------------------------------------------------
CREATE TABLE dispatcher_log (
    log_id        INT AUTO_INCREMENT PRIMARY KEY,
    dispatcher_id INT          NOT NULL,
    flight_id     INT,
    action        VARCHAR(40)  NOT NULL,
    notes         TEXT,
    occurred_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_log_dispatcher FOREIGN KEY (dispatcher_id)
        REFERENCES dispatcher(dispatcher_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_log_flight     FOREIGN KEY (flight_id)
        REFERENCES flight(flight_id)         ON UPDATE CASCADE ON DELETE SET NULL,
    INDEX idx_log_time (occurred_at)
) ENGINE=InnoDB;

-- =====================================================================
--  ПРЕДСТАВЛЕННЯ (VIEWS)
-- =====================================================================

CREATE OR REPLACE VIEW v_flight_schedule AS
SELECT
    f.flight_id,
    f.flight_number,
    al.iata_code              AS airline,
    ac.registration           AS aircraft,
    ap1.iata_code             AS from_code,
    ap2.iata_code             AS to_code,
    f.scheduled_departure,
    f.scheduled_arrival,
    CONCAT(g.terminal, '-', g.number) AS gate,
    r.designation             AS runway,
    CONCAT(d.first_name, ' ', d.last_name) AS dispatcher,
    f.status
FROM flight f
    JOIN aircraft ac ON ac.aircraft_id = f.aircraft_id
    JOIN airline  al ON al.airline_id  = ac.airline_id
    JOIN airport  ap1 ON ap1.airport_id = f.departure_airport_id
    JOIN airport  ap2 ON ap2.airport_id = f.arrival_airport_id
    LEFT JOIN gate       g ON g.gate_id       = f.gate_id
    LEFT JOIN runway     r ON r.runway_id     = f.runway_id
    LEFT JOIN dispatcher d ON d.dispatcher_id = f.dispatcher_id;

CREATE OR REPLACE VIEW v_active_flights AS
SELECT * FROM v_flight_schedule
WHERE status IN ('boarding','departed','in_air','delayed');

-- =====================================================================
--  ЗБЕРЕЖЕНІ ПРОЦЕДУРИ
-- =====================================================================

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_assign_gate$$
CREATE PROCEDURE sp_assign_gate(IN p_flight_id INT, IN p_gate_id INT)
BEGIN
    DECLARE v_gate_status VARCHAR(10);
    SELECT status INTO v_gate_status FROM gate WHERE gate_id = p_gate_id;
    IF v_gate_status <> 'free' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Gate is not free';
    END IF;
    UPDATE flight SET gate_id = p_gate_id WHERE flight_id = p_flight_id;
    UPDATE gate   SET status  = 'occupied' WHERE gate_id = p_gate_id;
END$$

DROP PROCEDURE IF EXISTS sp_release_gate$$
CREATE PROCEDURE sp_release_gate(IN p_gate_id INT)
BEGIN
    UPDATE gate SET status = 'free' WHERE gate_id = p_gate_id;
END$$

DELIMITER ;

-- =====================================================================
--  ТРИГЕРИ
-- =====================================================================

DELIMITER $$

DROP TRIGGER IF EXISTS tr_flight_status_log$$
CREATE TRIGGER tr_flight_status_log
AFTER UPDATE ON flight
FOR EACH ROW
BEGIN
    IF NEW.status <> OLD.status AND NEW.dispatcher_id IS NOT NULL THEN
        INSERT INTO dispatcher_log(dispatcher_id, flight_id, action, notes)
        VALUES (NEW.dispatcher_id, NEW.flight_id,
                'status_change',
                CONCAT(OLD.status, ' -> ', NEW.status));
    END IF;
END$$

DELIMITER ;

-- =====================================================================
--  ДАНІ-ЗАПОВНЮВАЧІ (SEED DATA)
-- =====================================================================

INSERT INTO airline(name, iata_code, icao_code, country, headquarters, founded_year) VALUES
 ('Ukraine International Airlines','PS','AUI','Україна','Київ',1992),
 ('SkyUp Airlines','PQ','SQP','Україна','Київ',2016),
 ('LOT Polish Airlines','LO','LOT','Польща','Варшава',1929),
 ('Lufthansa','LH','DLH','Німеччина','Франкфурт',1953),
 ('Turkish Airlines','TK','THY','Туреччина','Стамбул',1933);

INSERT INTO airport(iata_code, icao_code, name, city, country, timezone) VALUES
 ('KBP','UKBB','Бориспіль','Київ','Україна','Europe/Kyiv'),
 ('LWO','UKLL','Львів ім. Данила Галицького','Львів','Україна','Europe/Kyiv'),
 ('ODS','UKOO','Одеса','Одеса','Україна','Europe/Kyiv'),
 ('WAW','EPWA','Варшава ім. Шопена','Варшава','Польща','Europe/Warsaw'),
 ('FRA','EDDF','Франкфурт','Франкфурт','Німеччина','Europe/Berlin'),
 ('IST','LTFM','Стамбул','Стамбул','Туреччина','Europe/Istanbul');

INSERT INTO aircraft(registration, model, manufacturer, airline_id, seats_total, max_range_km, status, year_built) VALUES
 ('UR-PSA','Boeing 737-800','Boeing',1,186,5765,'active',2015),
 ('UR-PSB','Boeing 737-900','Boeing',1,215,5900,'active',2016),
 ('UR-SQA','Boeing 737-800','Boeing',2,189,5600,'active',2018),
 ('SP-LOA','Embraer 195','Embraer',3,112,3990,'active',2019),
 ('D-AIXA','Airbus A350-900','Airbus',4,293,15000,'active',2020),
 ('TC-JJK','Boeing 777-300ER','Boeing',5,349,14490,'active',2017),
 ('UR-PSZ','Boeing 737-800','Boeing',1,186,5765,'maintenance',2014);

INSERT INTO runway(designation, length_m, width_m, surface, status) VALUES
 ('18L', 4000, 60,'concrete','operational'),
 ('18R', 3500, 45,'concrete','operational'),
 ('09',  3200, 45,'asphalt', 'operational'),
 ('27',  2800, 45,'asphalt', 'maintenance');

INSERT INTO gate(terminal, number, status) VALUES
 ('A','1','free'),('A','2','free'),('A','3','free'),('A','4','occupied'),
 ('B','1','free'),('B','2','free'),('B','3','closed'),
 ('D','1','free'),('D','2','free'),('D','3','free');

INSERT INTO dispatcher(first_name, last_name, license_number, specialization, shift, hired_at) VALUES
 ('Іван','Коваль','ATC-1001','tower','day','2018-05-14'),
 ('Олена','Марченко','ATC-1002','approach','evening','2019-11-02'),
 ('Петро','Шевчук','ATC-1003','ground','night','2020-06-20'),
 ('Марія','Литвин','ATC-1004','radar','day','2021-03-11'),
 ('Андрій','Бондар','ATC-1005','tower','night','2022-08-05');

INSERT INTO crew(first_name, last_name, role, license_number, airline_id) VALUES
 ('Віктор','Гончар','captain','CPT-100',1),
 ('Денис','Ткачук','first_officer','FO-200',1),
 ('Ірина','Левченко','flight_attendant','FA-300',1),
 ('Назар','Мельник','flight_attendant','FA-301',1),
 ('Богдан','Савчук','captain','CPT-101',2),
 ('Юлія','Кравець','first_officer','FO-201',2),
 ('Marek','Kowalski','captain','CPT-200',3),
 ('Hans','Müller','captain','CPT-300',4),
 ('Ayşe','Yılmaz','flight_attendant','FA-400',5);

INSERT INTO passenger(first_name, last_name, passport_no, birth_date, citizenship) VALUES
 ('Олександр','Петренко','FA123456','1990-04-12','Україна'),
 ('Софія','Дорошенко','FB234567','1985-09-21','Україна'),
 ('Максим','Сидоренко','FC345678','2001-01-30','Україна'),
 ('Ніна','Коваленко','FD456789','1978-12-05','Україна'),
 ('Тарас','Шевчук','FE567890','1995-07-19','Україна'),
 ('Anna','Nowak','AA111222','1988-02-14','Польща'),
 ('John','Smith','US998877','1992-11-08','США');

INSERT INTO flight(flight_number, aircraft_id, departure_airport_id, arrival_airport_id,
                   scheduled_departure, scheduled_arrival, gate_id, runway_id, dispatcher_id, status) VALUES
 ('PS101',1,1,4,'2026-12-11 07:30:00','2026-12-11 09:00:00',1,1,1,'scheduled'),
 ('PS205',2,1,5,'2026-12-11 08:45:00','2026-12-11 11:10:00',2,2,1,'boarding'),
 ('PQ310',3,1,6,'2026-12-11 10:15:00','2026-12-11 13:40:00',5,1,2,'scheduled'),
 ('LO778',4,4,1,'2026-12-11 12:00:00','2026-12-11 14:10:00',8,3,2,'in_air'),
 ('LH1489',5,5,1,'2026-12-11 14:30:00','2026-12-11 17:45:00',9,1,3,'delayed'),
 ('TK462',6,6,1,'2026-12-11 16:20:00','2026-12-11 19:35:00',10,2,4,'scheduled'),
 ('PS102',1,4,1,'2026-12-11 20:00:00','2026-12-11 21:30:00',NULL,NULL,5,'scheduled');

INSERT INTO flight_crew(flight_id, crew_id) VALUES
 (1,1),(1,2),(1,3),(1,4),
 (2,1),(2,2),(2,3),
 (3,5),(3,6),
 (4,7),
 (5,8),
 (6,9);

INSERT INTO booking(flight_id, passenger_id, seat, price, class) VALUES
 (1,1,'12A',185.00,'economy'),
 (1,2,'12B',185.00,'economy'),
 (1,3,'3A', 540.00,'business'),
 (2,4,'5C', 620.00,'business'),
 (3,5,'22F',210.00,'economy'),
 (4,6,'14A',195.00,'economy'),
 (5,7,'7B', 720.00,'business');

INSERT INTO weather(airport_id, observed_at, temp_c, wind_speed, wind_dir, visibility_m, conditions) VALUES
 (1,'2026-12-10 20:00:00',-2.5,4.1,180,8000,'cloudy'),
 (1,'2026-12-10 22:00:00',-3.0,3.4,170,9000,'clear'),
 (2,'2026-12-10 20:00:00',-1.0,6.2,220,5000,'snow'),
 (4,'2026-12-10 20:00:00', 2.0,7.1,260,10000,'clear');

INSERT INTO dispatcher_log(dispatcher_id, flight_id, action, notes) VALUES
 (1,2,'boarding_started','Pax ~ 180, on-time'),
 (2,4,'takeoff_cleared','Runway 09, wind 180/4'),
 (3,5,'delay_notice','ATC flow control, 45 min');

-- =====================================================================
--  ПРАВА ДОСТУПУ (для контейнерного користувача)
-- =====================================================================

-- Клієнти старих версій (наприклад, стандартний JDBC у DBeaver) не підтримують
-- caching_sha2_password без SSL, тому використовуємо класичний плагін.
CREATE USER IF NOT EXISTS 'app'@'%'
    IDENTIFIED WITH mysql_native_password BY 'app_pass';
ALTER USER 'app'@'%' IDENTIFIED WITH mysql_native_password BY 'app_pass';
GRANT ALL PRIVILEGES ON airport_dispatch.* TO 'app'@'%';
FLUSH PRIVILEGES;
