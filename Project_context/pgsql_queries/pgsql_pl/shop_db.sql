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
