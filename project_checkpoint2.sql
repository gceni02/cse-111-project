-- =====================================================================
-- CSE 111 Fall 2026 | Checkpoint 2: schema + sample data
-- Run once on an empty database to create Checkpoint2-dbase.sqlite3.
--   Tables (9), indexes (6), triggers (2), and seed data.
-- Views and the animal-move trigger are created by Checkpoint2-script.sql.
-- =====================================================================

PRAGMA foreign_keys = ON;

-- ---------------------------------------------------------------------
-- TABLES (Checkpoint 1 schema, plus Animals.current_tank_id and the
-- WaterQualityLogs table so every use case in the diagram is supported)
-- ---------------------------------------------------------------------
CREATE TABLE Species (
    species_id INTEGER PRIMARY KEY,
    common_name VARCHAR(100) NOT NULL,
    scientific_name VARCHAR(150) NOT NULL UNIQUE,
    diet_type VARCHAR(50) NOT NULL
);

CREATE TABLE Suppliers (
    supplier_id INTEGER PRIMARY KEY,
    company_name VARCHAR(150) NOT NULL UNIQUE,
    contact_email VARCHAR(100) NOT NULL,
    phone_number VARCHAR(20),
    lead_time_days INTEGER NOT NULL CHECK (lead_time_days >= 0)
);

CREATE TABLE Tanks (
    tank_id INTEGER PRIMARY KEY,
    tank_name VARCHAR(100) NOT NULL,
    location VARCHAR(100) NOT NULL,
    volume_gallons INTEGER NOT NULL CHECK (volume_gallons > 0),
    is_active BOOLEAN DEFAULT 1
);

CREATE TABLE Staff (
    employee_id INTEGER PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    role VARCHAR(50) NOT NULL,
    assigned_tank_id INTEGER,
    FOREIGN KEY (assigned_tank_id) REFERENCES Tanks(tank_id)
        ON UPDATE CASCADE ON DELETE SET NULL
);

CREATE TABLE Animals (
    animal_id INTEGER PRIMARY KEY,
    name VARCHAR(100),
    birth_date DATE,
    weight_kg DECIMAL(8,2) CHECK (weight_kg > 0.0),
    species_id INTEGER NOT NULL,
    supplier_id INTEGER NOT NULL,
    current_tank_id INTEGER,
    FOREIGN KEY (species_id) REFERENCES Species(species_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (supplier_id) REFERENCES Suppliers(supplier_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (current_tank_id) REFERENCES Tanks(tank_id)
        ON UPDATE CASCADE ON DELETE SET NULL
);

CREATE TABLE FeedingEvents (
    event_id INTEGER PRIMARY KEY,
    event_timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    event_status VARCHAR(30) NOT NULL
        CHECK (event_status IN ('SCHEDULED','IN_PROGRESS','COMPLETED','SKIPPED')),
    conducted_by_employee_id INTEGER NOT NULL,
    FOREIGN KEY (conducted_by_employee_id) REFERENCES Staff(employee_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE TankSpecies (
    tank_id INTEGER NOT NULL,
    species_id INTEGER NOT NULL,
    section_label VARCHAR(20) NOT NULL,
    quantity_recommended INTEGER NOT NULL DEFAULT 1 CHECK (quantity_recommended >= 0),
    last_reviewed_date DATE,
    PRIMARY KEY (tank_id, species_id),
    FOREIGN KEY (tank_id) REFERENCES Tanks(tank_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (species_id) REFERENCES Species(species_id)
        ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE FeedingLineItems (
    event_id INTEGER NOT NULL,
    item_number INTEGER NOT NULL,
    animal_id INTEGER NOT NULL,
    fed_in_tank_id INTEGER,
    quantity_given DECIMAL(6,2) NOT NULL CHECK (quantity_given > 0.0),
    food_type VARCHAR(50) NOT NULL,
    PRIMARY KEY (event_id, item_number),
    UNIQUE (event_id, animal_id),
    FOREIGN KEY (event_id) REFERENCES FeedingEvents(event_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (animal_id) REFERENCES Animals(animal_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (fed_in_tank_id) REFERENCES Tanks(tank_id)
        ON UPDATE CASCADE ON DELETE SET NULL
);

CREATE TABLE WaterQualityLogs (
    log_id INTEGER PRIMARY KEY,
    tank_id INTEGER NOT NULL,
    recorded_by_employee_id INTEGER NOT NULL,
    recorded_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ph DECIMAL(4,2) NOT NULL CHECK (ph BETWEEN 0 AND 14),
    temperature_c DECIMAL(5,2) NOT NULL CHECK (temperature_c > 0),
    salinity_ppt DECIMAL(5,2) NOT NULL CHECK (salinity_ppt >= 0),
    ammonia_ppm DECIMAL(5,2) NOT NULL CHECK (ammonia_ppm >= 0),
    alert_flag INTEGER NOT NULL DEFAULT 0 CHECK (alert_flag IN (0,1)),
    FOREIGN KEY (tank_id) REFERENCES Tanks(tank_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (recorded_by_employee_id) REFERENCES Staff(employee_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- ---------------------------------------------------------------------
--INDEXES
-- ---------------------------------------------------------------------
CREATE INDEX idx_species_common_name ON Species(common_name);
CREATE INDEX idx_animals_species ON Animals(species_id);
CREATE INDEX idx_animals_tank ON Animals(current_tank_id);
CREATE INDEX idx_staff_tank ON Staff(assigned_tank_id);
CREATE INDEX idx_feeding_events_ts ON FeedingEvents(event_timestamp);
CREATE INDEX idx_wq_tank_time ON WaterQualityLogs(tank_id, recorded_at);

-- ---------------------------------------------------------------------
-- TRIGGERS
-- ---------------------------------------------------------------------
-- 1. Flag a water quality reading outside the safe range
CREATE TRIGGER trg_wq_flag_alert
AFTER INSERT ON WaterQualityLogs
BEGIN
    UPDATE WaterQualityLogs
    SET alert_flag = 1
    WHERE log_id = NEW.log_id
      AND (ph < 7.8 OR ph > 8.5 OR ammonia_ppm > 0.25);
END;

-- 2. A line item may only name a tank that is approved for the animal's species
CREATE TRIGGER trg_feeding_tank_approved
BEFORE INSERT ON FeedingLineItems
WHEN NEW.fed_in_tank_id IS NOT NULL
BEGIN
    SELECT RAISE(ABORT, 'Species is not approved for the tank it was fed in')
    WHERE NOT EXISTS (
        SELECT 1
        FROM Animals a
        JOIN TankSpecies ts ON ts.species_id = a.species_id
        WHERE a.animal_id = NEW.animal_id
          AND ts.tank_id = NEW.fed_in_tank_id
    );
END;

-- ---------------------------------------------------------------------
-- SAMPLE DATA
-- ---------------------------------------------------------------------
INSERT INTO Species (species_id, common_name, scientific_name, diet_type) VALUES
    (1, 'Clownfish',            'Amphiprion ocellaris',        'Omnivore'),
    (2, 'Blue Tang',            'Paracanthurus hepatus',       'Herbivore'),
    (3, 'Green Sea Turtle',     'Chelonia mydas',              'Herbivore'),
    (4, 'Blacktip Reef Shark',  'Carcharhinus melanopterus',   'Carnivore'),
    (5, 'Moon Jellyfish',       'Aurelia aurita',              'Planktivore'),
    (6, 'Giant Pacific Octopus','Enteroctopus dofleini',       'Carnivore'),
    (7, 'Garden Eel',           'Heteroconger hassi',          'Planktivore'),
    (8, 'Lined Seahorse',       'Hippocampus erectus',         'Carnivore'),
    (9, 'Cownose Ray',          'Rhinoptera bonasus',          'Carnivore');

INSERT INTO Suppliers (supplier_id, company_name, contact_email, phone_number, lead_time_days) VALUES
    (1, 'Pacific Marine Collectors', 'orders@pacmarine.example.com',    '831-555-0101', 14),
    (2, 'Blue Reef Aquaculture',     'sales@bluereef.example.com',      '305-555-0144', 21),
    (3, 'Coastal Rescue Network',    'intake@coastalrescue.example.org','619-555-0172',  3),
    (4, 'OceanFeed Supply Co.',      'support@oceanfeed.example.com',   NULL,            7);

INSERT INTO Tanks (tank_id, tank_name, location, volume_gallons, is_active) VALUES
    (1, 'Coral Reef Gallery', 'Hall A',        12000, 1),
    (2, 'Shark Lagoon',       'Hall B',        60000, 1),
    (3, 'Sea Turtle Cove',    'Hall B',        30000, 1),
    (4, 'Jelly Room',         'Hall C',          800, 1),
    (5, 'Touch Pool',         'Hall A',         1500, 1),
    (6, 'Quarantine Tank',    'Back of House',   500, 1),
    (7, 'Old Kelp Tank',      'Hall D',         9000, 0);

INSERT INTO Staff (employee_id, first_name, last_name, email, role, assigned_tank_id) VALUES
    (1, 'Maria',  'Alvarez',  'maria.alvarez@aquabase.example.org',  'Animal Keeper',      1),
    (2, 'Devon',  'Brooks',   'devon.brooks@aquabase.example.org',   'Animal Keeper',      2),
    (3, 'Priya',  'Nair',     'priya.nair@aquabase.example.org',     'Animal Keeper',      3),
    (4, 'Tom',    'Nguyen',   'tom.nguyen@aquabase.example.org',     'Animal Keeper',      4),
    (5, 'Elena',  'Kowalski', 'elena.kowalski@aquabase.example.org', 'Veterinarian',       NULL),
    (6, 'Samuel', 'Okafor',   'samuel.okafor@aquabase.example.org',  'Facility Manager',   NULL),
    (7, 'Hannah', 'Lee',      'hannah.lee@aquabase.example.org',     'Animal Keeper',      1),
    (8, 'Marcus', 'Reed',     'marcus.reed@aquabase.example.org',    'Husbandry Technician',6);

INSERT INTO TankSpecies (tank_id, species_id, section_label, quantity_recommended, last_reviewed_date) VALUES
    (1, 1, 'Anemone Wall',   6, '2026-09-15'),
    (1, 2, 'Open Water',     4, '2026-09-15'),
    (1, 8, 'Seagrass Nook',  3, '2026-08-30'),
    (2, 4, 'Main Basin',     5, '2026-09-01'),
    (2, 9, 'Main Basin',     4, '2026-09-01'),
    (3, 3, 'Beach Shelf',    2, '2026-09-20'),
    (3, 2, 'Reef Edge',      3, '2026-09-20'),
    (4, 5, 'Main Tank',     30, '2026-10-01'),
    (5, 9, 'Shallow Pool',   3, '2026-10-02'),
    (5, 8, 'Shallow Pool',   2, '2026-10-02'),
    (6, 6, 'Isolation A',    1, NULL),
    (6, 1, 'Isolation B',    2, NULL),
    (7, 2, 'Kelp Forest',    5, '2025-06-01'),
    (7, 4, 'Kelp Forest',    2, '2025-06-01');

INSERT INTO Animals (animal_id, name, birth_date, weight_kg, species_id, supplier_id, current_tank_id) VALUES
    ( 1, 'Nemo',            '2024-03-10',   0.02, 1, 2, 1),
    ( 2, 'Marlin',          '2023-11-02',   0.03, 1, 2, 1),
    ( 3, 'Coral',           '2024-06-21',   0.02, 1, 2, 1),
    ( 4, 'Dory',            '2022-05-14',   0.25, 2, 1, 1),
    ( 5, 'Bubbles',         '2022-08-30',   0.28, 2, 1, 1),
    ( 6, 'Azure',           '2023-01-19',   0.30, 2, 1, 3),
    ( 7, 'Crush',           '1996-04-02', 140.00, 3, 3, 3),
    ( 8, 'Squirt',          '2005-07-11',  95.50, 3, 3, 3),
    ( 9, 'Finn',            '2018-09-09',  18.40, 4, 1, 2),
    (10, 'Blaze',           '2017-02-25',  21.10, 4, 1, 2),
    (11, 'Shadow',          '2019-12-03',  16.75, 4, 1, 2),
    (12, 'Jelly Colony A',  NULL,           NULL, 5, 2, 4),
    (13, 'Jelly Colony B',  NULL,           NULL, 5, 2, 4),
    (14, 'Inky',            '2021-04-18',  12.60, 6, 3, 6),
    (15, 'Seabiscuit',      '2025-02-14',   0.01, 8, 2, 1),
    (16, 'Misty',           '2025-03-01',   0.01, 8, 2, 5),
    (17, 'Gadget',          '2025-03-01',   0.01, 8, 2, 1),
    (18, 'Pebble',          '2020-06-06',   0.21, 2, 1, 1),
    (19, 'Dash',            '2024-09-09',   0.02, 1, 1, 6),
    (20, 'Sandy',           '2012-08-23',  70.00, 3, 3, NULL);

INSERT INTO FeedingEvents (event_id, event_timestamp, event_status, conducted_by_employee_id) VALUES
    ( 1, '2026-10-26 08:00:00', 'COMPLETED',   1),
    ( 2, '2026-10-26 09:30:00', 'COMPLETED',   2),
    ( 3, '2026-10-26 10:15:00', 'COMPLETED',   3),
    ( 4, '2026-10-27 08:05:00', 'COMPLETED',   1),
    ( 5, '2026-10-27 09:40:00', 'COMPLETED',   2),
    ( 6, '2026-10-27 11:00:00', 'SKIPPED',     4),
    ( 7, '2026-10-28 08:00:00', 'COMPLETED',   7),
    ( 8, '2026-10-28 09:30:00', 'IN_PROGRESS', 2),
    ( 9, '2026-11-06 08:00:00', 'SCHEDULED',   1),
    (10, '2026-11-06 09:30:00', 'SCHEDULED',   2);

INSERT INTO FeedingLineItems (event_id, item_number, animal_id, fed_in_tank_id, quantity_given, food_type) VALUES
    (1, 1,  1, 1, 0.01, 'Flake'),
    (1, 2,  2, 1, 0.01, 'Flake'),
    (1, 3,  3, 1, 0.01, 'Flake'),
    (1, 4,  4, 1, 0.05, 'Algae sheet'),
    (1, 5,  5, 1, 0.05, 'Algae sheet'),
    (1, 6, 15, 1, 0.02, 'Mysis shrimp'),
    (2, 1,  9, 2, 1.50, 'Herring'),
    (2, 2, 10, 2, 1.80, 'Herring'),
    (2, 3, 11, 2, 1.40, 'Squid'),
    (3, 1,  7, 3, 2.50, 'Seagrass mix'),
    (3, 2,  8, 3, 2.00, 'Seagrass mix'),
    (3, 3,  6, 3, 0.06, 'Algae sheet'),
    (4, 1,  1, 1, 0.01, 'Flake'),
    (4, 2,  2, 1, 0.01, 'Flake'),
    (4, 3,  4, 1, 0.05, 'Algae sheet'),
    (4, 4, 17, 1, 0.02, 'Mysis shrimp'),
    (4, 5, 18, 1, 0.05, 'Algae sheet'),
    (5, 1,  9, 2, 1.60, 'Herring'),
    (5, 2, 10, 2, 1.70, 'Squid'),
    (5, 3, 11, 2, 1.50, 'Herring'),
    (7, 1,  3, 1, 0.01, 'Flake'),
    (7, 2,  5, 1, 0.05, 'Algae sheet'),
    (7, 3, 15, 1, 0.02, 'Mysis shrimp'),
    (7, 4, 19, 6, 0.01, 'Flake'),
    (7, 5, 14, NULL,0.40, 'Crab'),
    (8, 1,  9, 2, 1.50, 'Herring');

-- alert_flag is set automatically by trg_wq_flag_alert
INSERT INTO WaterQualityLogs (tank_id, recorded_by_employee_id, recorded_at, ph, temperature_c, salinity_ppt, ammonia_ppm) VALUES
    (1, 1, '2026-10-26 07:30:00', 8.10, 25.5, 35.0, 0.02),
    (1, 1, '2026-10-27 07:30:00', 8.20, 25.6, 35.1, 0.03),
    (1, 7, '2026-10-28 07:30:00', 7.70, 25.9, 34.8, 0.05),
    (2, 2, '2026-10-26 08:30:00', 8.00, 24.0, 34.5, 0.10),
    (2, 2, '2026-10-27 08:30:00', 8.10, 24.1, 34.6, 0.12),
    (2, 2, '2026-10-28 08:30:00', 8.00, 24.2, 34.4, 0.30),
    (3, 3, '2026-10-26 09:00:00', 8.20, 26.0, 35.0, 0.04),
    (3, 3, '2026-10-27 09:00:00', 8.20, 26.1, 35.0, 0.03),
    (4, 4, '2026-10-27 09:00:00', 8.00, 18.0, 35.0, 0.01),
    (4, 4, '2026-10-28 09:00:00', 8.00, 18.1, 35.2, 0.02),
    (5, 7, '2026-10-27 10:00:00', 8.10, 22.0, 34.0, 0.05),
    (6, 8, '2026-10-26 08:00:00', 8.00, 15.0, 35.0, 0.06),
    (6, 8, '2026-10-28 08:00:00', 8.30, 15.2, 35.0, 0.08);
