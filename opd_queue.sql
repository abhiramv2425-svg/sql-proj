-- Hospital OPD Queue Management: ANSI SQL practice script
-- Covers: DDL, constraints, DML, joins, aggregation, subqueries, CASE, window functions, views

-- 1. Schema
CREATE TABLE departments (
    dept_id   INTEGER PRIMARY KEY,
    dept_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE doctors (
    doctor_id INTEGER PRIMARY KEY,
    name      VARCHAR(80) NOT NULL,
    dept_id   INTEGER NOT NULL,
    FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);

CREATE TABLE patients (
    patient_id INTEGER PRIMARY KEY,
    name       VARCHAR(80) NOT NULL,
    age        INTEGER CHECK (age >= 0)
);

CREATE TABLE tokens (
    token_id   INTEGER PRIMARY KEY,
    patient_id INTEGER NOT NULL,
    doctor_id  INTEGER NOT NULL,
    priority   VARCHAR(10) NOT NULL CHECK (priority IN ('EMERGENCY', 'SENIOR', 'NORMAL')),
    status     VARCHAR(10) NOT NULL CHECK (status IN ('WAITING', 'SERVED', 'CANCELLED')),
    wait_mins  INTEGER,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id),
    FOREIGN KEY (doctor_id)  REFERENCES doctors(doctor_id)
);

-- 2. Sample data
INSERT INTO departments VALUES (1, 'Cardiology'), (2, 'Orthopedics'), (3, 'General Medicine');

INSERT INTO doctors VALUES
    (1, 'Dr. Nair', 1), (2, 'Dr. Menon', 2), (3, 'Dr. Thomas', 3);

INSERT INTO patients VALUES
    (1, 'Asha', 34), (2, 'Ravi', 67), (3, 'Meera', 45),
    (4, 'Joseph', 72), (5, 'Anil', 29), (6, 'Sneha', 52);

INSERT INTO tokens VALUES
    (1, 1, 3, 'NORMAL',    'SERVED',    25),
    (2, 2, 1, 'SENIOR',    'SERVED',    15),
    (3, 3, 2, 'NORMAL',    'SERVED',    40),
    (4, 4, 1, 'EMERGENCY', 'SERVED',     5),
    (5, 5, 3, 'NORMAL',    'WAITING', NULL),
    (6, 6, 1, 'NORMAL',    'WAITING', NULL),
    (7, 2, 3, 'SENIOR',    'CANCELLED', NULL);

-- 3. Queries

-- Q1: Waiting patients with doctor and department (JOIN)
SELECT t.token_id, p.name AS patient, d.name AS doctor, dp.dept_name, t.priority
FROM tokens t
JOIN patients p    ON p.patient_id = t.patient_id
JOIN doctors d     ON d.doctor_id  = t.doctor_id
JOIN departments dp ON dp.dept_id  = d.dept_id
WHERE t.status = 'WAITING';

-- Q2: Average wait time per department (GROUP BY)
SELECT dp.dept_name, COUNT(*) AS served_count, AVG(t.wait_mins) AS avg_wait
FROM tokens t
JOIN doctors d      ON d.doctor_id = t.doctor_id
JOIN departments dp ON dp.dept_id  = d.dept_id
WHERE t.status = 'SERVED'
GROUP BY dp.dept_name;

-- Q3: Doctors with more than one token (HAVING)
SELECT d.name, COUNT(*) AS total_tokens
FROM tokens t
JOIN doctors d ON d.doctor_id = t.doctor_id
GROUP BY d.name
HAVING COUNT(*) > 1;

-- Q4: Patients whose wait was above the overall average (subquery)
SELECT p.name, t.wait_mins
FROM tokens t
JOIN patients p ON p.patient_id = t.patient_id
WHERE t.wait_mins > (SELECT AVG(wait_mins) FROM tokens WHERE status = 'SERVED');

-- Q5: Queue order: emergency first, then senior, then normal (CASE + ORDER BY)
SELECT t.token_id, p.name, t.priority
FROM tokens t
JOIN patients p ON p.patient_id = t.patient_id
WHERE t.status = 'WAITING'
ORDER BY CASE t.priority WHEN 'EMERGENCY' THEN 1 WHEN 'SENIOR' THEN 2 ELSE 3 END,
         t.token_id;

-- Q6: Rank doctors by patients served (window function)
SELECT d.name, COUNT(*) AS served,
       RANK() OVER (ORDER BY COUNT(*) DESC) AS rnk
FROM tokens t
JOIN doctors d ON d.doctor_id = t.doctor_id
WHERE t.status = 'SERVED'
GROUP BY d.name;

-- Q7: Patients who have never been cancelled (NOT EXISTS)
SELECT p.name
FROM patients p
WHERE NOT EXISTS (
    SELECT 1 FROM tokens t
    WHERE t.patient_id = p.patient_id AND t.status = 'CANCELLED'
);

-- 4. View for a live dashboard
CREATE VIEW waiting_queue AS
SELECT t.token_id, p.name AS patient, dp.dept_name, t.priority
FROM tokens t
JOIN patients p     ON p.patient_id = t.patient_id
JOIN doctors d      ON d.doctor_id  = t.doctor_id
JOIN departments dp ON dp.dept_id   = d.dept_id
WHERE t.status = 'WAITING';

-- 5. Update: serve the next patient
UPDATE tokens SET status = 'SERVED', wait_mins = 10 WHERE token_id = 5;
