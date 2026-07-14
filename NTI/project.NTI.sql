/*A*/
SELECT *
FROM[dbo].[Sales] ;

SELECT COLUMN_NAME, DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = '[dbo].[Sales]';

SELECT
SUM(CASE WHEN [Order_ID] IS NULL THEN 1 ELSE 0 END) AS OrderID_Nulls,
SUM(CASE WHEN [Customer_ID] IS NULL THEN 1 ELSE 0 END) AS CustomerID_Nulls,
SUM(CASE WHEN Sales IS NULL THEN 1 ELSE 0 END) AS Sales_Nulls,
SUM(CASE WHEN Profit IS NULL THEN 1 ELSE 0 END) AS Profit_Nulls,
SUM(CASE WHEN [Postal_Code] IS NULL THEN 1 ELSE 0 END) AS PostalCode_Nulls
FROM [dbo].[Sales];

SELECT[Order_ID],[Product_ID],[Customer_ID],
    COUNT(*) AS Duplicate_Count FROM [dbo].[Sales]
GROUP BY[Order_ID],[Product_ID],[Customer_ID]
HAVING COUNT(*) > 1;

SELECT *
FROM [dbo].[Sales]
WHERE Sales <= 0;

SELECT *
FROM [dbo].[Sales]
WHERE Quantity <= 0;

SELECT *
FROM [dbo].[Sales]
WHERE Discount < 0
OR Discount > 1;

SELECT *
FROM [dbo].[Sales]
WHERE [Ship_Date] < [Order_Date];

/*	Active vs Inactive Customers*/
WITH LastPurchase AS
(
      SELECT [Customer_ID], MAX([Order_Date]) AS LastPurchaseDate
    FROM dbo.Sales
    GROUP BY [Customer_ID]) 
    SELECT *FROM LastPurchase
WHERE LastPurchaseDate >= DATEADD(DAY,-90,(SELECT MAX([Order_Date]) FROM dbo.Sales));


WITH LastPurchase AS
(
    SELECT [Customer_ID],
        MAX([Order_Date]) AS LastPurchaseDate
    FROM dbo.Sales
    GROUP BY [Customer_ID]
)

SELECT *
FROM LastPurchase
WHERE LastPurchaseDate < DATEADD(DAY,-90,(SELECT MAX([Order_Date]) FROM dbo.Sales));


/*New Customers*/
WITH FirstPurchase AS
(
    SELECT
        [Customer_ID],
        MIN([Order_Date]) AS FirstPurchase
    FROM dbo.Sales
    GROUP BY [Customer_ID]
)

SELECT
    YEAR(FirstPurchase) AS Year,
    MONTH(FirstPurchase) AS Month,
    COUNT(*) AS NewCustomers
FROM FirstPurchase
GROUP BY
    YEAR(FirstPurchase),
    MONTH(FirstPurchase)
ORDER BY
    Year,
    Month;

    /*Repeat Customers*/
    SELECT[Customer_ID],COUNT(DISTINCT [Order_ID]) AS OrdersCount
FROM dbo.Sales GROUP BY [Customer_ID]
HAVING COUNT(DISTINCT [Order_ID]) > 1;



/*Churned Customers*/
WITH MonthlyCustomers AS
(
    SELECT DISTINCT
        YEAR([Order_Date]) AS Year,
        MONTH([Order_Date]) AS Month,
              [Customer_ID]
    FROM dbo.Sales
)
SELECT *
FROM MonthlyCustomers;

/**/
WITH MonthlyCustomers AS
(
    SELECT DISTINCT
        YEAR([Order_Date]) AS Year,
        MONTH([Order_Date]) AS Month,
        [Customer_ID]
    FROM dbo.Sales
)
SELECT m1.Year,m1.Month,
    COUNT(*) AS ChurnedCustomers
FROM MonthlyCustomers m1
LEFT JOIN MonthlyCustomers m2
ON m1.Customer_ID = m2.Customer_ID
AND DATEADD(MONTH,1,DATEFROMPARTS(m1.Year,m1.Month,1))
    = DATEFROMPARTS(m2.Year,m2.Month,1)
WHERE m2.Customer_ID IS NULL
GROUP BY
    m1.Year,
    m1.Month
ORDER BY
    m1.Year,
    m1.Month;



    /*B*//*Active Customers*/
    SELECT YEAR(Order_Date) AS Year,MONTH(Order_Date) AS Month,
    COUNT(DISTINCT Customer_ID) AS Active_Customers
FROM dbo.Sales
GROUP BY YEAR(Order_Date), MONTH(Order_Date)
ORDER BY Year, Month;


/* Churn Rate*/
WITH MonthlyCustomers AS
(
    SELECT DISTINCT
        DATEFROMPARTS(YEAR(Order_Date), MONTH(Order_Date), 1) AS MonthDate,
        Customer_ID
    FROM dbo.Sales
),

MonthlyActive AS
(
    SELECT
        MonthDate,
        COUNT(DISTINCT Customer_ID) AS ActiveCustomers
    FROM MonthlyCustomers
    GROUP BY MonthDate
),

Churned AS
(
    SELECT
        m1.MonthDate,
        COUNT(*) AS ChurnedCustomers
    FROM MonthlyCustomers m1
    LEFT JOIN MonthlyCustomers m2
        ON m1.Customer_ID = m2.Customer_ID
       AND m2.MonthDate = DATEADD(MONTH, 1, m1.MonthDate)
    WHERE m2.Customer_ID IS NULL
    GROUP BY m1.MonthDate
)

SELECT
    c.MonthDate,
    c.ChurnedCustomers,
    LAG(a.ActiveCustomers) OVER(ORDER BY c.MonthDate) AS PreviousActiveCustomers,
    ROUND(
        c.ChurnedCustomers * 100.0 /
        LAG(a.ActiveCustomers) OVER(ORDER BY c.MonthDate),2
    ) AS ChurnRate
FROM Churned c
JOIN MonthlyActive a
ON c.MonthDate = a.MonthDate
ORDER BY c.MonthDate;

/*Retention Rate*/
WITH CustomerOrders AS
(
    SELECT Customer_ID,COUNT(DISTINCT Order_ID) AS OrdersCount
    FROM dbo.Sales
    GROUP BY Customer_ID
)

SELECT
    ROUND(COUNT(CASE WHEN OrdersCount > 1 THEN 1 END) *100.0/ COUNT(*),2) AS RetentionRate
FROM CustomerOrders;

/*AOV*/
SELECT SUM(Sales) / COUNT(DISTINCT Order_ID) AS AOV
FROM dbo.Sales;
 
 /*LTV*/
 SELECT SUM(Sales) / COUNT(DISTINCT Customer_ID) AS LTV
FROM dbo.Sales;

/* Top Product*/
SELECT TOP 5
    Product_Name,
    SUM(Sales) AS TotalSales
FROM dbo.Sales
GROUP BY Product_Name
ORDER BY TotalSales DESC;

/*Top Catogory*/
SELECT Category, SUM(Sales) AS TotalSales
FROM dbo.Sales
GROUP BY Category
ORDER BY TotalSales DESC;
/*Top Sub Catogory*/
SELECT Sub_Category,SUM(Sales) AS TotalSales
FROM dbo.Sales
GROUP BY Sub_Category
ORDER BY TotalSales DESC;
/*RFM*/
WITH CustomerSummary AS
(
    SELECT Customer_ID,COUNT(DISTINCT Order_ID) AS Frequency,SUM(Sales) AS Monetary
    FROM dbo.Sales
    GROUP BY Customer_ID
)
SELECT Customer_ID,Frequency,Monetary,
    CASE
        WHEN Frequency >= 5 AND Monetary >= 5000 THEN 'High Value'
        WHEN Frequency >= 5 THEN 'Loyal'
        WHEN Monetary >= 5000 THEN 'Big Spender'
        ELSE 'Low Value'
    END AS CustomerSegment
FROM CustomerSummary;