-- Active: 1796118256746@@127.0.0.1@5432@shop_db
CREATE DATABASE shop_db;


CREATE table users(
    rule_id BIGINT genrated always as identity primary key,

    
)

/* Postgress Structure
A cluster can contain multiple databases.
A database can contain multiple schemas.
A schema can contain multiple table
*/

-- Schema contain the objects like Table, view, procedures, functions, sequences, types
-- view : stored sql query that gonna reuse again, only select query :
/*
create view high_salary_emp as select * from employees order by salary desc limit 5;
*/

-- MATERIALIZED VIEW : stores result of the select query, need to update when data changes
/*
create MATERIALIZED VIEW employees_city as select employee_name, city from 
employee;

if data changes then :
REFRESH MATERIALIZED VIEW employees_city;
*/

-- FUNCTION : Reusable block of SQL code that gonna perform task and return result
/*
CREATE FUNCTION add_numbers(a INT, b INT) 
RETURNS INT
LANGUAGE SQL
AS $$ 
    SELECT a+b;
    $$;

calling an functin :
select add_numbers(23,34);
*/

-- PROCEDURE : procedure is reusable block of SQL code used to perform operation or tasks

/*
CREATE PROCEDURE update_salary(emp_id INT)
LANGUAGE SQL
AS $$
    UPDATE employee 
    SET salary = salary + 5000
    WHERE empid=emp_id;
    $$;

calling the procedure 
CALL update_salary(126);
*/

-- SEQUENCE : is an object that auto genrate next number for table rows

/*
CREATE SEQUENCE emp_id_seq START 1 INCREMENT 1;

usage
empid INT DEFAULT nextval('emp_id_seq')

functions
nextval(), currval(), setval()
*/

-- TYPE : pgsql allow to create and store custom data-type

/*
CREATE TYPE emp_status AS ENUM(
'active', 'inactive', 'on_leave'
);

usage 
status emp_status

*/
