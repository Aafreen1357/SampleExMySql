-- Create database
CREATE DATABASE PracticeRLS;
USE PracticeRLS;

-- Create three user accounts that demonstrate different access capabilities
-- Note: In MySQL, users need host specification. Using '%' for any host.
-- In production, you should specify specific hosts for security
CREATE USER 'Manager'@'%' IDENTIFIED BY 'manager_password';
CREATE USER 'SalesRep1'@'%' IDENTIFIED BY 'salesrep1_password';
CREATE USER 'SalesRep2'@'%' IDENTIFIED BY 'salesrep2_password';

-- Create the main table to hold data
CREATE TABLE Orders (
    OrderID int,
    SalesRep varchar(50),
    Product varchar(50),
    Quantity smallint
);

-- Populate the table with six rows of data, showing three orders for each sales representative
INSERT INTO Orders VALUES (1, 'SalesRep1', 'Valve', 5);
INSERT INTO Orders VALUES (2, 'SalesRep1', 'Wheel', 2);
INSERT INTO Orders VALUES (3, 'SalesRep1', 'Valve', 4);
INSERT INTO Orders VALUES (4, 'SalesRep2', 'Bracket', 2);
INSERT INTO Orders VALUES (5, 'SalesRep2', 'Wheel', 5);
INSERT INTO Orders VALUES (6, 'SalesRep2', 'Seat', 5);

SELECT * FROM Orders;

-- Grant privileges to users
-- Manager gets full access to the base table
GRANT SELECT ON PracticeRLS.Orders TO 'Manager'@'%';

-- Create a security function (stored function in MySQL)
-- This function checks if the current user should see a specific row
DELIMITER //
CREATE FUNCTION security_predicate(sales_rep VARCHAR(50))
RETURNS BOOLEAN
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE current_user_name VARCHAR(50);
    
    -- Get the current user (without @host part)
    SET current_user_name = SUBSTRING_INDEX(USER(), '@', 1);
    
    -- Return TRUE if the sales rep matches current user OR current user is Manager
    RETURN (sales_rep = current_user_name OR current_user_name = 'Manager');
END //
DELIMITER ;

-- Create a secure view that implements row-level filtering
CREATE VIEW SecureOrders AS
SELECT OrderID, SalesRep, Product, Quantity
FROM Orders
WHERE security_predicate(SalesRep) = TRUE;

-- Grant access to the secure view for sales reps
GRANT SELECT ON PracticeRLS.SecureOrders TO 'SalesRep1'@'%';
GRANT SELECT ON PracticeRLS.SecureOrders TO 'SalesRep2'@'%';

-- Also grant Manager access to the secure view (though they also have direct table access)
GRANT SELECT ON PracticeRLS.SecureOrders TO 'Manager'@'%';

-- Grant EXECUTE permission on the function to all users
GRANT EXECUTE ON FUNCTION PracticeRLS.security_predicate TO 'Manager'@'%';
GRANT EXECUTE ON FUNCTION PracticeRLS.security_predicate TO 'SalesRep1'@'%';
GRANT EXECUTE ON FUNCTION PracticeRLS.security_predicate TO 'SalesRep2'@'%';

-- Test the filtering by switching users
-- Note: In MySQL, you would need to reconnect as different users to test this properly
-- The following are example queries that each user would run:

/*
-- As SalesRep1 (should only see their 3 orders):
SELECT * FROM SecureOrders;

-- As SalesRep2 (should only see their 3 orders):
SELECT * FROM SecureOrders;

-- As Manager (should see all 6 orders):
SELECT * FROM Orders;  -- Direct table access
-- OR
SELECT * FROM SecureOrders;  -- Through secure view
*/

-- Alternative approach: Create individual views for each sales rep
-- This might be more practical in some scenarios

CREATE VIEW SalesRep1Orders AS
SELECT OrderID, SalesRep, Product, Quantity
FROM Orders
WHERE SalesRep = 'SalesRep1';

CREATE VIEW SalesRep2Orders AS
SELECT OrderID, SalesRep, Product, Quantity
FROM Orders
WHERE SalesRep = 'SalesRep2';

-- Grant access to individual views
GRANT SELECT ON PracticeRLS.SalesRep1Orders TO 'SalesRep1'@'%';
GRANT SELECT ON PracticeRLS.SalesRep2Orders TO 'SalesRep2'@'%';

-- Manager can access all views
GRANT SELECT ON PracticeRLS.SalesRep1Orders TO 'Manager'@'%';
GRANT SELECT ON PracticeRLS.SalesRep2Orders TO 'Manager'@'%';

-- Cleanup section
/*
-- To clean up resources:
DROP VIEW IF EXISTS SecureOrders;
DROP VIEW IF EXISTS SalesRep1Orders;
DROP VIEW IF EXISTS SalesRep2Orders;
DROP FUNCTION IF EXISTS security_predicate;
DROP TABLE IF EXISTS Orders;
DROP USER IF EXISTS 'SalesRep1'@'%';
DROP USER IF EXISTS 'SalesRep2'@'%';
DROP USER IF EXISTS 'Manager'@'%';
DROP DATABASE IF EXISTS PracticeRLS;
*/