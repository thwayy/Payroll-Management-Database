-- create database
CREATE DATABASE ca_payrolldb;

-- use database
USE ca_payrolldb;


-- create 7 tables: departments, positions, employees, payroll_periods, payruns, bonuses and deductions

CREATE TABLE DEPARTMENTS (
    department_id INT PRIMARY KEY,
    department_name VARCHAR(50) NOT NULL
);

CREATE TABLE POSITIONS (
    position_id INT PRIMARY KEY,
    position_name VARCHAR(50) NOT NULL,
    department_id INT NOT NULL,
    pay_type VARCHAR(10) NOT NULL CHECK (pay_type IN ('Hourly', 'Salary')), 
    base_rate DECIMAL(10,2), -- base_rate can be hourly wage or annual amount
    FOREIGN KEY (department_id) REFERENCES DEPARTMENTS(department_id)
);

CREATE TABLE EMPLOYEES (
    employee_id INT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    bank_account VARCHAR(20) NOT NULL,
    position_id INT NOT NULL,
    hire_date DATE NOT NULL,
    termination_date DATE,
    FOREIGN KEY (position_id) REFERENCES POSITIONS(position_id)
);

CREATE TABLE PAYROLL_PERIODS (
    period_id INT PRIMARY KEY,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    period_label VARCHAR(20) NOT NULL,
    status VARCHAR(10) NOT NULL CHECK (status IN ('Pending','Paid'))
);


CREATE TABLE PAYRUNS (
    payrun_id INT PRIMARY KEY,
    period_id INT NOT NULL,
    employee_id INT NOT NULL,
    hours_worked DECIMAL(5,2),
    payment_date DATE,
    status VARCHAR(10) NOT NULL CHECK (status IN ('Pending','Paid')),
    FOREIGN KEY (period_id) REFERENCES PAYROLL_PERIODS(period_id),
    FOREIGN KEY (employee_id) REFERENCES EMPLOYEES(employee_id)
);

CREATE TABLE BONUSES (
    bonus_id INT PRIMARY KEY,
    payrun_id INT NOT NULL,
    bonus_type VARCHAR(50),
    bonus_amount DECIMAL(10,2),
    bonus_date DATE NOT NULL,
    FOREIGN KEY (payrun_id) REFERENCES PAYRUNS(payrun_id)
);

CREATE TABLE DEDUCTIONS (
    deduction_id INT PRIMARY KEY,
    payrun_id INT NOT NULL,
    deduction_type VARCHAR(50),
    deduction_amount DECIMAL(10,2),
    FOREIGN KEY (payrun_id) REFERENCES PAYRUNS(payrun_id)
);


-- insert sample data
-- Departments
INSERT INTO DEPARTMENTS VALUES
(1, 'Kitchen'),
(2, 'Front of House'),
(3, 'Management');

-- Positions
INSERT INTO POSITIONS VALUES
(1, 'Cook', 1, 'Hourly', 18),
(2, 'Server', 2, 'Hourly', 12), 
(3, 'Manager', 3, 'Salary', 65000); 

-- Employees
INSERT INTO EMPLOYEES VALUES
(1, 'John', 'Smith', '12345678', 1, '2020-01-10', NULL),
(2, 'Maria', 'Garcia', '87654321', 2, '2021-03-01', NULL),
(3, 'Robert', 'Wilson', '45671234', 3, '2019-05-15', NULL);

-- Payroll Periods
INSERT INTO PAYROLL_PERIODS VALUES
(1, '2024-10-01', '2024-10-31', 'Oct-2024', 'Paid'),
(2, '2024-11-01', '2024-11-30', 'Nov-2024', 'Paid'),
(3, '2024-12-01', '2024-12-31', 'Dec-2024', 'Pending');

-- Payruns
INSERT INTO PAYRUNS VALUES
(1, 1, 1, 80, '2024-10-31', 'Paid'),
(2, 1, 2, 75, '2024-10-31', 'Paid'),
(3, 1, 3, NULL, '2024-10-31', 'Paid'),
(4, 2, 1, 82, '2024-11-30', 'Paid'),
(5, 2, 2, 78, '2024-11-30', 'Paid'),
(6, 2, 3, NULL, '2024-12-30', 'Pending');

-- Bonuses
INSERT INTO BONUSES VALUES
(1, 1, 'Performance', 200, '2024-10-25'),
(2, 2, 'Holiday', 100, '2024-10-28'),
(3, 3, 'Year-End', 500, '2024-10-30'),
(4, 4, 'Holiday', 150, '2024-11-30');

-- Deductions
INSERT INTO DEDUCTIONS VALUES
(1, 1, 'Federal Tax', 150),
(2, 1, 'Social Security', 80),
(3, 2, 'Federal Tax', 120),
(4, 3, 'Health Insurance', 100),
(5, 4, 'Federal Tax', 160),
(6, 5, 'Health Insurance', 90);


-- BUSINESS REQUIREMENT QUERIES
-- 1. calculate payment for each employee per pay_period
-- creating a view to calculate gross_pay (so that the values are reusable)

CREATE VIEW gross_pay_view AS 
	SELECT 
    e.employee_id,
    e.first_name,
    e.last_name,
    pp.period_label,
    p.pay_type,
    p.base_rate,
    pr.hours_worked,
    CASE 
        WHEN p.pay_type = 'Hourly' THEN pr.hours_worked * p.base_rate
        WHEN p.pay_type = 'Salary' THEN p.base_rate / 12
        ELSE 0
    END AS gross_pay,
    COALESCE(SUM(b.bonus_amount), 0) AS bonuses, -- coalesce to replace NULL values with zero
    COALESCE(SUM(d.deduction_amount), 0) AS deductions 
FROM EMPLOYEES e
JOIN POSITIONS p ON e.position_id = p.position_id
JOIN PAYRUNS pr ON e.employee_id = pr.employee_id
JOIN PAYROLL_PERIODS pp ON pr.period_id = pp.period_id
-- use left join so that payrun records would still appear even if bonuses and deductions were NULL
LEFT JOIN BONUSES b ON pr.payrun_id = b.payrun_id  
LEFT JOIN DEDUCTIONS d ON pr.payrun_id = d.payrun_id
WHERE pr.status = 'Paid'
GROUP BY 
    e.employee_id, 
    e.first_name, 
    e.last_name, 
    pp.period_label, 
    p.pay_type,
    p.base_rate, 
    pr.hours_worked,
    p.pay_type; 

-- quering gross pay view
SELECT * FROM gross_pay_view;

-- creating net pay view
CREATE VIEW net_pay_view AS
	SELECT *, ROUND((gross_pay + bonuses - deductions),2) AS net_pay
FROM gross_pay_view;

-- quering net pay view
SELECT * FROM net_pay_view;

-- 2. calculating employee total 'lifetime' cost
SELECT
    employee_id,
    first_name,
    last_name,
    SUM(net_pay) AS lifetime_cost
FROM net_pay_view
GROUP BY employee_id;


-- 3. track unpaid/pending payments
SELECT pr.payrun_id,  e.first_name, e.last_name, pp.period_label, pr.status FROM PAYRUNS pr
JOIN EMPLOYEES e ON e.employee_id = pr.employee_id
JOIN PAYROLL_PERIODS pp ON pr.period_id = pp.period_id
WHERE pr.status = 'Pending';
