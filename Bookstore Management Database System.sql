
-- Create Database for Bookstore Management System

CREATE DATABASE IF NOT EXISTS BookStoreDB;
USE BookStoreDB;


-- Create COUNTRY table (Referenced by Publisher)

CREATE TABLE COUNTRY (
    COUNTRYID INT AUTO_INCREMENT PRIMARY KEY,
    COUNTRYNAME VARCHAR(50) NOT NULL
);


-- Create PUBLISHER table
-- Stores publishers of books
CREATE TABLE PUBLISHER (
    PUBLISHERID INT AUTO_INCREMENT PRIMARY KEY,
    PUBLISHERNAME VARCHAR(50) NOT NULL,
    PUBLISHEREMAIL VARCHAR(35) UNIQUE NOT NULL,
    COUNTRYID INT,
    FOREIGN KEY (COUNTRYID) REFERENCES COUNTRY(COUNTRYID)
);


-- Create BOOK table
-- Stores books with price and quantity
-- ==============================================
CREATE TABLE BOOK (
    BOOKID INT AUTO_INCREMENT PRIMARY KEY,
    TITLE VARCHAR(100) NOT NULL,
    PRICE DECIMAL(10,2) NOT NULL,
    QUANTITY INT DEFAULT 0,
    PUBLISHERID INT,
    FOREIGN KEY (PUBLISHERID) REFERENCES PUBLISHER(PUBLISHERID)
);

-- ==============================================
-- Create SALE table
-- Stores information about sales transactions
-- ==============================================
CREATE TABLE SALE (
    SALEID INT AUTO_INCREMENT PRIMARY KEY,
    SALETOTAL DECIMAL(10,2) DEFAULT 0,
    SALEDATE DATE NOT NULL
);

-- ==============================================
-- Create SALELINE table
-- Stores line items of each sale
-- ==============================================
CREATE TABLE SALELINE (
    SALELINEID INT AUTO_INCREMENT PRIMARY KEY,
    SALEID INT,
    LINENO INT,
    QUANTITY INT,
    BOOKID INT,
    FOREIGN KEY (SALEID) REFERENCES SALE(SALEID),
    FOREIGN KEY (BOOKID) REFERENCES BOOK(BOOKID)
);

-- ==============================================
-- Create BOOKORDER table
-- Stores book orders and whether they are received
-- ==============================================
CREATE TABLE BOOKORDER (
    BOID INT AUTO_INCREMENT PRIMARY KEY,
    BOOKID INT,
    QUANTITY INT,
    RECEIVED BOOL DEFAULT FALSE,
    FOREIGN KEY (BOOKID) REFERENCES BOOK(BOOKID)
);

-- ==============================================
-- Stored Procedure: INSERTING_PUBLISHER
-- Inserts a new publisher into the PUBLISHER table
-- with transaction handling (commit/rollback on error)
-- ==============================================
DELIMITER //
CREATE PROCEDURE INSERTING_PUBLISHER(
    IN _PUBLISHERNAME VARCHAR(50),
    IN _PUBLISHEREMAIL VARCHAR(35),
    IN _COUNTRYID INT
)
BEGIN
     DECLARE sql_error BOOLEAN DEFAULT FALSE;
     DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
     BEGIN 
     SET sql_error = true;
     END ;
     START TRANSACTION;
INSERT INTO PUBLISHER(PUBLISHERNAME,PUBLISHEREMAIL,COUNTRYID) VALUES(_PUBLISHERNAME,_PUBLISHEREMAIL,_COUNTRYID);
IF sql_error = FALSE THEN 
COMMIT;
ELSE 
ROLLBACK;
END IF;
END //
DELIMITER ;

-- ==============================================
-- Stored Procedure: INSERT_SALE_SALELINE
-- Creates a new sale in SALE and adds items into SALELINE
-- Also applies transaction handling
-- ==============================================
DELIMITER //
CREATE PROCEDURE INSERT_SALE_SALELINE(
    IN _LINENO INT,
    _QUANTITY INT,
    IN _BOOKID INT
)
BEGIN
     DECLARE SALEID INT;
     DECLARE SALEDATE DATE;
     DECLARE SALETOTAL DECIMAL(10,2) DEFAULT 0;
     DECLARE sql_error BOOLEAN DEFAULT FALSE;
     DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
     
     BEGIN 
     SET 
        sql_error = true;
	 END;
     START TRANSACTION;
	 INSERT INTO SALE(SALETOTAL,SALEDATE) VALUES(SALETOTAL,CURDATE());
     SET SALEID = LAST_INSERT_ID();
     INSERT INTO SALELINE(SALEID,LINENO,QUANTITY,BOOKID) VALUES (SALEID,_LINENO,_QUANTITY,_BOOKID);
     
     IF sql_error = FALSE THEN 
     COMMIT;
     ELSE
     ROLLBACK;
     END IF;
     
END //
DELIMITER ;
 
-- ==============================================
-- Stored Procedure: RECEIVEORDER
-- Updates BOOKORDER as received (TRUE) when an order is received
-- Uses transaction handling to ensure consistency
-- ==============================================
DELIMITER //
CREATE PROCEDURE RECEIVEORDER(
    IN _BOID INT,
    IN _RECEIVED BOOL
)
BEGIN
   DECLARE SQL_ERROR BOOLEAN DEFAULT FALSE;
   DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
   BEGIN 
      SET SQL_ERROR = TRUE;
	END;
     START TRANSACTION;
    IF _RECEIVED = TRUE THEN
	    UPDATE BOOKORDER
        SET RECEIVED = TRUE 
        WHERE BOID = _BOID;
	IF SQL_ERROR = FALSE THEN 
    COMMIT;
    ELSE 
    ROLLBACK;
    END IF ;
    END IF ;
END //
DELIMITER ;

-- ==============================================
-- Trigger: RECEIVED
-- After updating BOOKORDER, automatically increases
-- the quantity of the corresponding BOOK
-- ==============================================
DELIMITER //
CREATE TRIGGER RECEIVED
AFTER UPDATE ON bookorder
FOR EACH ROW
BEGIN
      UPDATE Book  
      SET book.quantity = book.quantity + (SELECT quantity FROM bookorder WHERE bookorder.bookid = NEW.bookid)
      WHERE book.bookid = NEW.bookid;
END //
DELIMITER ;

-- ==============================================
-- Trigger: UPDATE_SALETOTAL
-- After inserting a SALELINE, automatically updates
-- the total sale amount in SALE
-- ==============================================
DELIMITER //
CREATE TRIGGER UPDATE_SALETOTAL
AFTER INSERT ON SALELINE
FOR EACH ROW
BEGIN 
UPDATE SALE 
SET SALE.SALETOTAL = (SELECT B.PRICE * S.QUANTITY 
                      FROM BOOK AS B 
                      JOIN SALELINE AS S ON B.BOOKID = S.BOOKID 
                      WHERE S.SALEID = NEW.SALEID)
WHERE SALEID = NEW.SALEID;
END 
//
DELIMITER ;
