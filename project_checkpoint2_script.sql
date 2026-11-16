-- ============================================================================
-- CSE 111 Fall 2026: Project Checkpoint 2
-- Project Title: AquaBase: Aquarium Exhibit & Animal Management System
-- Team Members: Gleen Ceniceros, Jordan Huynh
-- ============================================================================

-- ============================================================================
-- SCHEMA MODIFICATIONS SINCE CHECKPOINT 1
-- ============================================================================
-- 1. New table WaterQualityLogs (tank_id, recorded_by_employee_id, recorded_at,
--    ph, temperature_c, salinity_ppt, ammonia_ppm, alert_flag). It adds two 1:N
--    relationships (Tanks -> WaterQualityLogs, Staff -> WaterQualityLogs) and
--    supports the "Record Water Quality Check" and "Review Water Quality
--    Alerts" use cases from the Checkpoint 1 use case diagram.
-- 2. New column Animals.current_tank_id (nullable FK to Tanks, ON UPDATE CASCADE
--    ON DELETE SET NULL) records which tank each animal currently lives in,
--    adding a 1:N relationship Tanks -> Animals.
-- 3. Performance indexes added: Species(common_name), Animals(species_id),
--    Animals(current_tank_id), Staff(assigned_tank_id),
--    FeedingEvents(event_timestamp), WaterQualityLogs(tank_id, recorded_at).
-- 4. Triggers stored in the database file: trg_wq_flag_alert (sets alert_flag
--    when pH or ammonia is out of range) and trg_feeding_tank_approved (rejects
--    a feeding line item whose tank is not approved for the animal's species).
-- 5. Objects created by this script: view v_tank_occupancy (Statement 29) and
--    trigger trg_animal_move_check (Statement 31).
-- All other tables, columns, keys, and constraints are unchanged from Checkpoint 1.
-- ============================================================================

-- ============================================================================
-- MEMBER CONTRIBUTIONS SUMMARY (GROUPED AT THE TOP)
-- ============================================================================
-- SECTION 1: SIMPLE STATEMENTS
-- Statement 01: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 02: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 03: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 04: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 05: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 06: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 07: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 08: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 09: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 10: Gleen Ceniceros: 100%, Jordan Huynh: 0%
--
-- SECTION 2: INTERMEDIATE STATEMENTS
-- Statement 11: Gleen Ceniceros: 0%, Jordan Huynh: 100%
-- Statement 12: Gleen Ceniceros: 0%, Jordan Huynh: 100%
-- Statement 13: Gleen Ceniceros: 0%, Jordan Huynh: 100%
-- Statement 14: Gleen Ceniceros: 0%, Jordan Huynh: 100%
-- Statement 15: Gleen Ceniceros: 0%, Jordan Huynh: 100%
-- Statement 16: Gleen Ceniceros: 0%, Jordan Huynh: 100%
-- Statement 17: Gleen Ceniceros: 0%, Jordan Huynh: 100%
-- Statement 18: Gleen Ceniceros: 0%, Jordan Huynh: 100%
-- Statement 19: Gleen Ceniceros: 0%, Jordan Huynh: 100%
-- Statement 20: Gleen Ceniceros: 0%, Jordan Huynh: 100%
-- Statement 21: Gleen Ceniceros: 0%, Jordan Huynh: 100%
--
-- SECTION 3: COMPLEX STATEMENTS
-- Statement 22: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 23: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 24: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 25: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 26: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 27: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 28: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 29: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 30: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 31: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- Statement 32: Gleen Ceniceros: 100%, Jordan Huynh: 0%
-- ============================================================================

PRAGMA foreign_keys = ON;
.headers on
.mode column


-- ============================================================================
-- SECTION 1: SIMPLE STATEMENTS (Statements 1 to 10)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Statement 01: Active Tanks by Size
-- Explanation: List the name, location, and volume of every active tank,
--              largest first.
-- ----------------------------------------------------------------------------
SELECT tank_name, location, volume_gallons
FROM Tanks
WHERE is_active = 1
ORDER BY volume_gallons DESC;

-- ----------------------------------------------------------------------------
-- Statement 02: Heavy Animals Filter
-- Explanation: Find every animal weighing more than 10 kg, with its weight,
--              heaviest first.
-- ----------------------------------------------------------------------------
SELECT animal_id, name, weight_kg
FROM Animals
WHERE weight_kg > 10
ORDER BY weight_kg DESC;

-- ----------------------------------------------------------------------------
-- Statement 03: Distinct Diet Types
-- Explanation: List each diet type that appears in the species catalog,
--              without duplicates.
-- ----------------------------------------------------------------------------
SELECT DISTINCT diet_type
FROM Species
ORDER BY diet_type;

-- ----------------------------------------------------------------------------
-- Statement 04: Species Name Pattern Search
-- Explanation: Find species whose common name contains "Turtle" or "Shark"
--              using pattern matching.
-- ----------------------------------------------------------------------------
SELECT species_id, common_name, scientific_name
FROM Species
WHERE common_name LIKE '%Turtle%' OR common_name LIKE '%Shark%'
ORDER BY common_name;

-- ----------------------------------------------------------------------------
-- Statement 05: Animal Weight Summary
-- Explanation: Compute the number of animals with a recorded weight, plus the
--              total, average, and maximum weight in kilograms.
-- ----------------------------------------------------------------------------
SELECT COUNT(weight_kg) AS weighed_animals,
       ROUND(SUM(weight_kg), 2) AS total_kg,
       ROUND(AVG(weight_kg), 2) AS average_kg,
       MAX(weight_kg) AS heaviest_kg
FROM Animals;

-- ----------------------------------------------------------------------------
-- Statement 06: Insert New Supplier
-- Explanation: Register a new animal supplier with a 10-day lead time in the
--              Suppliers table.
-- ----------------------------------------------------------------------------
INSERT INTO Suppliers (supplier_id, company_name, contact_email, phone_number, lead_time_days)
VALUES (5, 'Gulf Coast Marine Life', 'dispatch@gulfcoast.example.com', '713-555-0188', 10);

-- ----------------------------------------------------------------------------
-- Statement 07: Log Animal Acquisition
-- Explanation: Record a newly acquired cownose ray from the new supplier and
--              place it in the Shark Lagoon.
-- ----------------------------------------------------------------------------
INSERT INTO Animals (name, birth_date, weight_kg, species_id, supplier_id, current_tank_id)
VALUES ('Ripple', '2025-05-12', 9.80, 9, 5, 2);

-- ----------------------------------------------------------------------------
-- Statement 08: Record Water Quality Check
-- Explanation: Insert a low-pH reading for the Touch Pool; the trigger
--              trg_wq_flag_alert automatically sets its alert_flag to 1.
-- ----------------------------------------------------------------------------
INSERT INTO WaterQualityLogs (tank_id, recorded_by_employee_id, recorded_at, ph, temperature_c, salinity_ppt, ammonia_ppm)
VALUES (5, 7, '2026-11-05 09:15:00', 7.60, 22.1, 34.0, 0.04);

-- ----------------------------------------------------------------------------
-- Statement 09: Update Recommended Species Count
-- Explanation: Raise the recommended number of blue tangs in the Coral Reef
--              Gallery by 2 and stamp the review date.
-- ----------------------------------------------------------------------------
UPDATE TankSpecies
SET quantity_recommended = quantity_recommended + 2,
    last_reviewed_date = '2026-11-05'
WHERE tank_id = 1 AND species_id = 2;

-- ----------------------------------------------------------------------------
-- Statement 10: Delete Skipped Feeding Event
-- Explanation: Remove feeding event 6, a skipped event that never had any
--              line items.
-- ----------------------------------------------------------------------------
DELETE FROM FeedingEvents
WHERE event_id = 6 AND event_status = 'SKIPPED';


-- ============================================================================
-- SECTION 2: INTERMEDIATE STATEMENTS (Statements 11 to 21)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Statement 11: Verify Animal Eligibility (Multi-Table Join)
-- Explanation: List animals living in Sea Turtle Cove whose species is approved
--              for that tank, with the approved section label.
-- ----------------------------------------------------------------------------
SELECT A.animal_id,
       COALESCE(A.name, '(unnamed)') AS animal,
       SP.common_name,
       TS.section_label
FROM Animals A
JOIN Species SP ON SP.species_id = A.species_id
JOIN TankSpecies TS ON TS.species_id = A.species_id AND TS.tank_id = 3
WHERE A.current_tank_id = 3
ORDER BY A.animal_id;

-- ----------------------------------------------------------------------------
-- Statement 12: Full Feeding Detail (Six-Table Join)
-- Explanation: Show who fed which animal, what species it is, where it was fed,
--              and the food and quantity for all events on Oct 27.
-- ----------------------------------------------------------------------------
SELECT E.event_timestamp,
       ST.first_name || ' ' || ST.last_name AS keeper,
       COALESCE(A.name, '(unnamed)') AS animal,
       SP.common_name AS species,
       TK.tank_name AS fed_in,
       LI.food_type,
       LI.quantity_given
FROM FeedingEvents E
JOIN Staff ST ON ST.employee_id = E.conducted_by_employee_id
JOIN FeedingLineItems LI ON LI.event_id = E.event_id
JOIN Animals A ON A.animal_id = LI.animal_id
JOIN Species SP ON SP.species_id = A.species_id
LEFT JOIN Tanks TK ON TK.tank_id = LI.fed_in_tank_id
WHERE E.event_timestamp >= '2026-10-27' AND E.event_timestamp < '2026-10-28'
ORDER BY E.event_timestamp, LI.item_number;

-- ----------------------------------------------------------------------------
-- Statement 13: Food Usage by Type (GROUP BY)
-- Explanation: For each food type, count how many times it was served and
--              compute the total and average quantity in kilograms.
-- ----------------------------------------------------------------------------
SELECT food_type,
       COUNT(*) AS times_served,
       ROUND(SUM(quantity_given), 2) AS total_kg,
       ROUND(AVG(quantity_given), 3) AS avg_kg
FROM FeedingLineItems
GROUP BY food_type
ORDER BY total_kg DESC;

-- ----------------------------------------------------------------------------
-- Statement 14: Crowded Tanks (GROUP BY & HAVING)
-- Explanation: Find tanks that currently hold more than 3 animals, with the
--              number of distinct species in each.
-- ----------------------------------------------------------------------------
SELECT T.tank_name,
       COUNT(A.animal_id) AS animals,
       COUNT(DISTINCT A.species_id) AS species
FROM Tanks T
JOIN Animals A ON A.current_tank_id = T.tank_id
GROUP BY T.tank_id, T.tank_name
HAVING COUNT(A.animal_id) > 3
ORDER BY animals DESC;

-- ----------------------------------------------------------------------------
-- Statement 15: Animals per Species Including Empty Species (LEFT JOIN)
-- Explanation: Count the animals held for every species, keeping species that
--              have no animals yet with a count of zero.
-- ----------------------------------------------------------------------------
SELECT SP.common_name, SP.diet_type, COUNT(A.animal_id) AS animal_count
FROM Species SP
LEFT JOIN Animals A ON A.species_id = SP.species_id
GROUP BY SP.species_id, SP.common_name, SP.diet_type
ORDER BY animal_count DESC, SP.common_name;

-- ----------------------------------------------------------------------------
-- Statement 16: Feeding Events Without Line Items (LEFT JOIN Anti-Join)
-- Explanation: Use a left outer join and a NULL filter to find feeding events
--              that have no animals logged against them.
-- ----------------------------------------------------------------------------
SELECT E.event_id, E.event_timestamp, E.event_status
FROM FeedingEvents E
LEFT JOIN FeedingLineItems LI ON LI.event_id = E.event_id
WHERE LI.event_id IS NULL
ORDER BY E.event_timestamp;

-- ----------------------------------------------------------------------------
-- Statement 17: Animals Heavier Than Their Species Average (Scalar Subquery)
-- Explanation: Find animals whose weight is above the average weight of all
--              animals of the same species.
-- ----------------------------------------------------------------------------
SELECT A1.name, SP.common_name, A1.weight_kg
FROM Animals A1
JOIN Species SP ON SP.species_id = A1.species_id
WHERE A1.weight_kg > (
    SELECT AVG(A2.weight_kg)
    FROM Animals A2
    WHERE A2.species_id = A1.species_id
)
ORDER BY SP.common_name, A1.weight_kg DESC;

-- ----------------------------------------------------------------------------
-- Statement 18: Open a Feeding Event
-- Explanation: Start feeding event 11 for keeper Priya Nair (employee 3) with
--              status IN_PROGRESS.
-- ----------------------------------------------------------------------------
INSERT INTO FeedingEvents (event_id, event_timestamp, event_status, conducted_by_employee_id)
VALUES (11, '2026-11-05 10:00:00', 'IN_PROGRESS', 3);

-- ----------------------------------------------------------------------------
-- Statement 19: Log Feeding Line Items (Multi-Row Insert)
-- Explanation: Add three line items to event 11, one per animal fed in Sea
--              Turtle Cove; trigger trg_feeding_tank_approved validates the tank.
-- ----------------------------------------------------------------------------
INSERT INTO FeedingLineItems (event_id, item_number, animal_id, fed_in_tank_id, quantity_given, food_type)
VALUES (11, 1, 7, 3, 2.50, 'Seagrass mix'),
       (11, 2, 8, 3, 2.00, 'Seagrass mix'),
       (11, 3, 6, 3, 0.06, 'Algae sheet');

-- ----------------------------------------------------------------------------
-- Statement 20: Complete Event Only If Items Exist (Conditional Update)
-- Explanation: Mark event 11 COMPLETED only if at least one line item has been
--              logged for it.
-- ----------------------------------------------------------------------------
UPDATE FeedingEvents
SET event_status = 'COMPLETED'
WHERE event_id = 11
  AND (SELECT COUNT(*) FROM FeedingLineItems WHERE event_id = 11) > 0;

-- ----------------------------------------------------------------------------
-- Statement 21: Reassign Keeper to Touch Pool (Subquery Update)
-- Explanation: Move keeper Hannah Lee to the tank named "Touch Pool", looking up
--              the tank id with a scalar subquery.
-- ----------------------------------------------------------------------------
UPDATE Staff
SET assigned_tank_id = (SELECT tank_id FROM Tanks WHERE tank_name = 'Touch Pool')
WHERE email = 'hannah.lee@aquabase.example.org';


-- ============================================================================
-- SECTION 3: COMPLEX STATEMENTS (Statements 22 to 32)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Statement 22: Keepers With Completed Events (Correlated EXISTS)
-- Explanation: Find staff who have conducted at least one feeding event with
--              status COMPLETED.
-- ----------------------------------------------------------------------------
SELECT S.first_name, S.last_name, S.role
FROM Staff S
WHERE EXISTS (
    SELECT 1
    FROM FeedingEvents E
    WHERE E.conducted_by_employee_id = S.employee_id
      AND E.event_status = 'COMPLETED'
)
ORDER BY S.last_name;

-- ----------------------------------------------------------------------------
-- Statement 23: Tanks Overdue for a Water Check (Correlated NOT EXISTS)
-- Explanation: Find active tanks with no water quality reading since Oct 28,
--              meaning a new check is overdue.
-- ----------------------------------------------------------------------------
SELECT T.tank_name, T.location
FROM Tanks T
WHERE T.is_active = 1
  AND NOT EXISTS (
      SELECT 1
      FROM WaterQualityLogs W
      WHERE W.tank_id = T.tank_id
        AND W.recorded_at >= '2026-10-28'
  );

-- ----------------------------------------------------------------------------
-- Statement 24: Species With No Animals (EXCEPT)
-- Explanation: Use set difference to list species that exist in the catalog
-- but have no animals in the collection.
-- ----------------------------------------------------------------------------
SELECT species_id, common_name
FROM Species
WHERE species_id IN (
    SELECT species_id FROM Species
    EXCEPT
    SELECT species_id FROM Animals
);

-- ----------------------------------------------------------------------------
-- Statement 25: Species Approved for Two Tanks (INTERSECT)
-- Explanation: Use set intersection to find species approved for both the Coral
-- Reef Gallery (tank 1) and Sea Turtle Cove (tank 3).
-- ----------------------------------------------------------------------------
SELECT SP.species_id, SP.common_name
FROM Species SP
WHERE SP.species_id IN (
    SELECT species_id FROM TankSpecies WHERE tank_id = 1
    INTERSECT
    SELECT species_id FROM TankSpecies WHERE tank_id = 3
);

-- ----------------------------------------------------------------------------
-- Statement 26: Staff and Supplier Contact Directory (UNION ALL)
-- Explanation: Build one combined contact list of internal staff and external
-- suppliers, labeled by affiliation.
-- ----------------------------------------------------------------------------
SELECT first_name || ' ' || last_name AS contact_name,
       email AS contact_email,
       'STAFF' AS affiliation
FROM Staff
UNION ALL
SELECT company_name, contact_email, 'SUPPLIER'
FROM Suppliers
ORDER BY affiliation, contact_name;

-- ----------------------------------------------------------------------------
-- Statement 27: Tank Water Quality Status (CTE with CASE)
-- Explanation: Summarize each tank's readings in a CTE, then use CASE to label
-- it ALERT, WATCH, or OK based on its worst readings.
-- ----------------------------------------------------------------------------
WITH TankReadings AS (
    SELECT tank_id,
           COUNT(*) AS readings,
           ROUND(AVG(ph), 2) AS avg_ph,
           MAX(ammonia_ppm) AS max_ammonia,
           MAX(alert_flag) AS had_alert
    FROM WaterQualityLogs
    GROUP BY tank_id
)
SELECT T.tank_name,
       R.readings,
       R.avg_ph,
       R.max_ammonia,
       CASE WHEN R.had_alert = 1 THEN 'ALERT'
            WHEN R.max_ammonia > 0.05 THEN 'WATCH'
            ELSE 'OK' END AS status
FROM Tanks T
JOIN TankReadings R ON R.tank_id = T.tank_id
ORDER BY R.max_ammonia DESC;

-- ----------------------------------------------------------------------------
-- Statement 28: Weight Rank Within Species (Window Function)
-- Explanation: Rank each animal by weight within its species using
--              DENSE_RANK() partitioned by species.
-- ----------------------------------------------------------------------------
SELECT SP.common_name,
       COALESCE(A.name, '(unnamed)') AS animal,
       A.weight_kg,
       DENSE_RANK() OVER (
           PARTITION BY A.species_id
           ORDER BY A.weight_kg DESC
       ) AS weight_rank
FROM Animals A
JOIN Species SP ON SP.species_id = A.species_id
WHERE A.weight_kg IS NOT NULL
ORDER BY SP.common_name, weight_rank, animal;

-- ----------------------------------------------------------------------------
-- Statement 29: Create Tank Occupancy View
-- Explanation: Create a view that reports animal and species counts for each
--              active tank, including tanks that are currently empty.
-- ----------------------------------------------------------------------------
DROP VIEW IF EXISTS v_tank_occupancy;

CREATE VIEW v_tank_occupancy AS
SELECT T.tank_id,
       T.tank_name,
       T.location,
       T.volume_gallons,
       COUNT(A.animal_id) AS animal_count,
       COUNT(DISTINCT A.species_id) AS species_count
FROM Tanks T
LEFT JOIN Animals A ON A.current_tank_id = T.tank_id
WHERE T.is_active = 1
GROUP BY T.tank_id, T.tank_name, T.location, T.volume_gallons;

-- ----------------------------------------------------------------------------
-- Statement 30: Query the Occupancy View
-- Explanation: Retrieve the occupancy dashboard, most crowded tanks first.
-- ----------------------------------------------------------------------------
SELECT tank_name, location, volume_gallons, animal_count, species_count
FROM v_tank_occupancy
ORDER BY animal_count DESC, tank_name;

-- ----------------------------------------------------------------------------
-- Statement 31: Animal Move Validation Trigger (Multi-Action)
-- Explanation: Create a trigger that blocks moving an animal into an inactive
--              tank or into a tank not approved for its species.
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_animal_move_check;

CREATE TRIGGER trg_animal_move_check
BEFORE UPDATE OF current_tank_id ON Animals
FOR EACH ROW
WHEN NEW.current_tank_id IS NOT NULL
BEGIN
    SELECT RAISE(ABORT, 'Destination tank is inactive')
    WHERE (SELECT is_active FROM Tanks WHERE tank_id = NEW.current_tank_id) = 0;

    SELECT RAISE(ABORT, 'Species is not approved for the destination tank')
    WHERE NOT EXISTS (
        SELECT 1
        FROM TankSpecies
        WHERE tank_id = NEW.current_tank_id
          AND species_id = NEW.species_id
    );
END;

-- ----------------------------------------------------------------------------
-- Statement 32: Move Animal Through the Trigger
-- Explanation: Move newly arrived turtle Sandy into Sea Turtle Cove; the trigger
--              allows it because green sea turtles are approved for that tank.
-- ----------------------------------------------------------------------------
UPDATE Animals
SET current_tank_id = 3
WHERE animal_id = 20;
