USE ElevateLabs_SQL_Project;
GO

-- Check imported records
SELECT COUNT(*) AS Total_Records
FROM dbo.[sample_-_superstore];

-- Preview first 10 records
SELECT TOP 10 *
FROM dbo.[sample_-_superstore];
SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'sample_-_superstore'
ORDER BY ORDINAL_POSITION;

USE ElevateLabs_SQL_Project;
GO

-- Q1. Display all records
SELECT *
FROM dbo.[sample_-_superstore];

-- Q2. Retrieve selected business columns
SELECT
    Order_ID,
    Order_Date,
    Customer_Name,
    Category,
    Sub_Category,
    Sales,
    Quantity,
    Profit
FROM dbo.[sample_-_superstore];

-- Q3. Identify unique product categories
SELECT DISTINCT Category
FROM dbo.[sample_-_superstore];

-- Q4. Find the 10 highest sales transactions
SELECT TOP 10 *
FROM dbo.[sample_-_superstore]
ORDER BY Sales DESC;

-- Q5. Transactions with sales greater than 500
SELECT *
FROM dbo.[sample_-_superstore]
WHERE Sales > 500;

-- Q6. Transactions with negative profit
SELECT *
FROM dbo.[sample_-_superstore]
WHERE Profit < 0;

-- Q7. Orders placed in 2023
SELECT *
FROM dbo.[sample_-_superstore]
WHERE YEAR(Order_Date) = 2023;

-- Q8. Technology category transactions
SELECT *
FROM dbo.[sample_-_superstore]
WHERE Category = 'Technology'
ORDER BY Sales DESC;

-- Q9. Overall business performance
SELECT
    SUM(Sales) AS Total_Sales,
    SUM(Profit) AS Total_Profit,
    AVG(Sales) AS Average_Sales,
    SUM(Quantity) AS Total_Quantity,
    COUNT(*) AS Total_Transactions
FROM dbo.[sample_-_superstore];

-- Q10. Sales and profit by category
SELECT
    Category,
    SUM(Sales) AS Total_Sales,
    SUM(Profit) AS Total_Profit
FROM dbo.[sample_-_superstore]
GROUP BY Category
ORDER BY Total_Sales DESC;

-- Q11. Regional performance
SELECT
    Region,
    SUM(Sales) AS Total_Sales,
    SUM(Profit) AS Total_Profit
FROM dbo.[sample_-_superstore]
GROUP BY Region
ORDER BY Total_Sales DESC;

-- Q12. Monthly sales trend
SELECT
    YEAR(Order_Date) AS Order_Year,
    MONTH(Order_Date) AS Order_Month,
    SUM(Sales) AS Monthly_Sales
FROM dbo.[sample_-_superstore]
GROUP BY YEAR(Order_Date), MONTH(Order_Date)
ORDER BY Order_Year, Order_Month;

-- Q13. Categories generating more than 100,000 in sales
SELECT
    Category,
    SUM(Sales) AS Total_Sales
FROM dbo.[sample_-_superstore]
GROUP BY Category
HAVING SUM(Sales) > 100000;

-- Q14. Customers with total sales above 5,000
SELECT
    Customer_ID,
    Customer_Name,
    SUM(Sales) AS Customer_Sales
FROM dbo.[sample_-_superstore]
GROUP BY Customer_ID, Customer_Name
HAVING SUM(Sales) > 5000;

-- Q15. Transactions with sales above average sales
SELECT *
FROM dbo.[sample_-_superstore]
WHERE Sales > (
    SELECT AVG(Sales)
    FROM dbo.[sample_-_superstore]
);

-- Q16. Products generating above-average profit
SELECT
    Product_Name,
    SUM(Profit) AS Total_Profit
FROM dbo.[sample_-_superstore]
GROUP BY Product_Name
HAVING SUM(Profit) > (
    SELECT AVG(Product_Profit)
    FROM (
        SELECT SUM(Profit) AS Product_Profit
        FROM dbo.[sample_-_superstore]
        GROUP BY Product_Name
    ) AS ProductSummary
);

CREATE VIEW dbo.vw_Category_Performance
AS
SELECT
    Category,
    Sub_Category,
    SUM(Sales) AS Total_Sales,
    SUM(Profit) AS Total_Profit,
    SUM(Quantity) AS Total_Quantity
FROM dbo.[sample_-_superstore]
GROUP BY Category, Sub_Category;
GO

-- Retrieve the view
SELECT *
FROM dbo.vw_Category_Performance
ORDER BY Total_Sales DESC; 


CREATE NONCLUSTERED INDEX IX_Superstore_Customer_ID
ON dbo.[sample_-_superstore](Customer_ID);
GO 

USE ElevateLabs_SQL_Project;
GO

-- Remove the table if it already exists
DROP TABLE IF EXISTS dbo.Dim_Customer;
GO

-- Create customer dimension
WITH CustomerData AS
(
    SELECT
        Customer_ID,
        Customer_Name,
        Segment,
        Country_Region,
        City,
        State_Province,
        Postal_Code,
        Region,
        ROW_NUMBER() OVER (
            PARTITION BY Customer_ID
            ORDER BY Customer_Name
        ) AS rn
    FROM dbo.[sample_-_superstore]
)
SELECT
    Customer_ID,
    Customer_Name,
    Segment,
    Country_Region,
    City,
    State_Province,
    Postal_Code,
    Region
INTO dbo.Dim_Customer
FROM CustomerData
WHERE rn = 1;
GO

SELECT *
FROM dbo.Dim_Customer;

DROP TABLE IF EXISTS dbo.Dim_Product;
GO

WITH ProductData AS
(
    SELECT
        Product_ID,
        Product_Name,
        Category,
        Sub_Category,
        ROW_NUMBER() OVER (
            PARTITION BY Product_ID
            ORDER BY Product_Name
        ) AS rn
    FROM dbo.[sample_-_superstore]
)
SELECT
    Product_ID,
    Product_Name,
    Category,
    Sub_Category
INTO dbo.Dim_Product
FROM ProductData
WHERE rn = 1;
GO

SELECT *
FROM dbo.Dim_Product; 

SELECT
    S.Order_ID,
    S.Order_Date,
    C.Customer_ID,
    C.Customer_Name,
    C.Segment,
    S.Sales,
    S.Profit
FROM dbo.[sample_-_superstore] AS S
INNER JOIN dbo.Dim_Customer AS C
    ON S.Customer_ID = C.Customer_ID;

    SELECT
    C.Customer_ID,
    C.Customer_Name,
    COUNT(S.Order_ID) AS Transaction_Count,
    COALESCE(SUM(S.Sales), 0) AS Total_Sales
FROM dbo.Dim_Customer AS C
LEFT JOIN dbo.[sample_-_superstore] AS S
    ON C.Customer_ID = S.Customer_ID
GROUP BY
    C.Customer_ID,
    C.Customer_Name
ORDER BY Total_Sales DESC;


SELECT
    P.Product_ID,
    P.Product_Name,
    P.Category,
    S.Order_ID,
    S.Sales,
    S.Profit
FROM dbo.[sample_-_superstore] AS S
RIGHT JOIN dbo.Dim_Product AS P
    ON S.Product_ID = P.Product_ID;

    SELECT
    C.Customer_Name,
    C.Segment,
    P.Product_Name,
    P.Category,
    SUM(S.Sales) AS Total_Sales,
    SUM(S.Profit) AS Total_Profit,
    SUM(S.Quantity) AS Total_Quantity
FROM dbo.[sample_-_superstore] AS S
INNER JOIN dbo.Dim_Customer AS C
    ON S.Customer_ID = C.Customer_ID
INNER JOIN dbo.Dim_Product AS P
    ON S.Product_ID = P.Product_ID
GROUP BY
    C.Customer_Name,
    C.Segment,
    P.Product_Name,
    P.Category
ORDER BY Total_Sales DESC;


SELECT TOP 10
    Customer_ID,
    Customer_Name,
    SUM(Sales) AS Total_Revenue,
    SUM(Profit) AS Total_Profit,
    COUNT(DISTINCT Order_ID) AS Total_Orders
FROM dbo.[sample_-_superstore]
GROUP BY Customer_ID, Customer_Name
ORDER BY Total_Revenue DESC;

SELECT
    Category,
    SUM(Sales) AS Total_Sales,
    SUM(Profit) AS Total_Profit,
    CAST(
        SUM(Profit) * 100.0 / NULLIF(SUM(Sales), 0)
        AS DECIMAL(10,2)
    ) AS Profit_Margin_Percentage
FROM dbo.[sample_-_superstore]
GROUP BY Category
ORDER BY Total_Profit DESC;

SELECT
    Product_ID,
    Product_Name,
    Category,
    SUM(Sales) AS Total_Sales,
    SUM(Profit) AS Total_Profit
FROM dbo.[sample_-_superstore]
GROUP BY Product_ID, Product_Name, Category
HAVING SUM(Profit) < 0
ORDER BY Total_Profit ASC;

SELECT
    Segment,
    COUNT(DISTINCT Customer_ID) AS Unique_Customers,
    COUNT(DISTINCT Order_ID) AS Total_Orders,
    SUM(Sales) AS Total_Sales,
    SUM(Profit) AS Total_Profit,
    AVG(Sales) AS Average_Transaction_Value
FROM dbo.[sample_-_superstore]
GROUP BY Segment
ORDER BY Total_Sales DESC;

SELECT
    Ship_Mode,
    COUNT(DISTINCT Order_ID) AS Total_Orders,
    SUM(Sales) AS Total_Sales,
    SUM(Profit) AS Total_Profit,
    AVG(DATEDIFF(DAY, Order_Date, Ship_Date))
        AS Average_Shipping_Days
FROM dbo.[sample_-_superstore]
GROUP BY Ship_Mode
ORDER BY Total_Orders DESC;

SELECT
    Discount,
    COUNT(*) AS Transaction_Count,
    SUM(Sales) AS Total_Sales,
    SUM(Profit) AS Total_Profit,
    AVG(Profit) AS Average_Profit
FROM dbo.[sample_-_superstore]
GROUP BY Discount
ORDER BY Discount;


SELECT
    SUM(CASE WHEN Customer_ID IS NULL THEN 1 ELSE 0 END)
        AS Missing_Customer_ID,
    SUM(CASE WHEN Product_ID IS NULL THEN 1 ELSE 0 END)
        AS Missing_Product_ID,
    SUM(CASE WHEN Order_Date IS NULL THEN 1 ELSE 0 END)
        AS Missing_Order_Date,
    SUM(CASE WHEN Sales IS NULL THEN 1 ELSE 0 END)
        AS Missing_Sales,
    SUM(CASE WHEN Profit IS NULL THEN 1 ELSE 0 END)
        AS Missing_Profit
FROM dbo.[sample_-_superstore];


SELECT
    Row_ID,
    COUNT(*) AS Duplicate_Count
FROM dbo.[sample_-_superstore]
GROUP BY Row_ID
HAVING COUNT(*) > 1;

SELECT *
FROM dbo.[sample_-_superstore]
WHERE Sales < 0
   OR Quantity <= 0
   OR Discount < 0
   OR Discount > 1
   OR Ship_Date < Order_Date;


   CREATE OR ALTER VIEW dbo.vw_Regional_Performance
AS
SELECT
    Region,
    Category,
    SUM(Sales) AS Total_Sales,
    SUM(Profit) AS Total_Profit,
    SUM(Quantity) AS Total_Quantity,
    COUNT(DISTINCT Order_ID) AS Total_Orders
FROM dbo.[sample_-_superstore]
GROUP BY Region, Category;
GO

SELECT *
FROM dbo.vw_Regional_Performance
ORDER BY Total_Sales DESC;


-- Customer index
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_Superstore_Customer_ID'
      AND object_id = OBJECT_ID('dbo.sample_-_superstore')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_Superstore_Customer_ID
    ON dbo.[sample_-_superstore](Customer_ID);
END;
GO

-- Product index
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_Superstore_Product_ID'
      AND object_id = OBJECT_ID('dbo.sample_-_superstore')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_Superstore_Product_ID
    ON dbo.[sample_-_superstore](Product_ID);
END;
GO

-- Order date index
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_Superstore_Order_Date'
      AND object_id = OBJECT_ID('dbo.sample_-_superstore')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_Superstore_Order_Date
    ON dbo.[sample_-_superstore](Order_Date);
END;
GO


EXEC sp_helpindex 'dbo.sample_-_superstore';

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT *
FROM dbo.[sample_-_superstore]
WHERE Customer_ID = 'HR-14830';

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;

-- Total source records
SELECT COUNT(*) AS Total_Records
FROM dbo.[sample_-_superstore];

-- Unique customers
SELECT COUNT(*) AS Unique_Customers
FROM dbo.Dim_Customer;

-- Unique products
SELECT COUNT(*) AS Unique_Products
FROM dbo.Dim_Product;

-- Check created views
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.VIEWS;

-- Check indexes
EXEC sp_helpindex 'dbo.sample_-_superstore';

