select count(8) as row1 from [dbo].[online_retail_II page 1];
select count(8) as row2 from [dbo].[online_retail_II page 2];

DROP TABLE IF EXISTS dbo.retailcombined;

-- Combine both years and convert types safely
SELECT
    invoice,
    stockcode,
    description,
    quantity,
    COALESCE(
        TRY_CONVERT(datetime2, invoicedate, 120),
        TRY_CONVERT(datetime2, invoicedate, 105)
    ) AS invoicedate,
    TRY_CONVERT(decimal(10,2), price) AS price,
    customer_id,
    country,
    '2009-2010' AS sourcesheet
INTO dbo.retailcombined
FROM [dbo].[online_retail_II page 1]

UNION ALL

SELECT
    invoice,
    stockcode,
    description,
    quantity,
    COALESCE(
        TRY_CONVERT(datetime2, invoicedate, 120),
        TRY_CONVERT(datetime2, invoicedate, 105)
    ) AS invoicedate,
    TRY_CONVERT(decimal(10,2), price) AS price,
    customer_id,
    country,
    '2010-2011' AS sourcesheet
FROM [dbo].[online_retail_II page 2];

SELECT TOP 100 * FROM dbo.retailcombined;

--confirm the conversion worked cleanly 
select count(*) as total_rows from dbo.retailcombined;
select count(*) as failed_dates from dbo.[online_retail_II page 1] where invoicedate is null;
select count(*) as failed_prices from dbo.[online_retail_II page 2] where price is null;

--data exploration
--check1 missing customer id 
select count(*) as missing_customerid from dbo.retailcombined where customer_id is null;
--check2 negative or zero quantity
select count(*) as negative_qty from dbo.retailcombined where Quantity <=0;
--check3 missing description
select count(*) as missing_description from dbo.retailcombined where description is null;
--check4 exactly duplicate rows 
select invoice, stockcode, description, quantity, invoicedate, price, customer_id, country,
    count(*) as exactdupecount 
from dbo.retailcombined
group by invoice, stockcode, description, quantity, invoicedate, price, customer_id, country 
having count(*) >1;
DROP TABLE IF EXISTS dbo.retailcleaned;

--deduplicate and produce the final cleaned table 
with deduped as (
    select *,
        row_number() over(
            partition by invoice, stockcode, description, quantity, invoicedate, price, customer_id, country
            order by(select null)
        )as rownum
    from dbo.retailcombined
)
select invoice, stockcode, description, quantity, invoicedate, price, customer_id, country, sourcesheet
into dbo.retailcleaned
from deduped 
where rownum=1;

select * from dbo.retailcleaned;

