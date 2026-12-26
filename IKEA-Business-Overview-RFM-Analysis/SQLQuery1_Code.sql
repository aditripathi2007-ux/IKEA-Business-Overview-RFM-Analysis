create database EcommerceCustomerAnalytics;
USE EcommerceCustomerAnalytics;
GO

-- Check rows count in each csv after import 

select 
count(*) as rows_2009_2010 from dbo.[year 2009-2010];
select 
count(*) as rows_2010_2011 from dbo.[year 2010-2011];

-- combine both tables into one "RetailCombined"

select 
	Invoice , StockCode , Description , Quantity,

	COALESCE(
		try_convert(datetime2 , InvoiceDate , 120),
		try_convert(datetime2 , InvoiceDate , 105)
	) as InvoiceDate,

	try_convert(decimal(10,2) , Price) as Price,
	Customer_ID , Country , '2009-2010' as SourceSheet
into dbo.RetailCombined
from dbo.[year 2009-2010]

union all

select 
	Invoice , StockCOde , Description , Quantity,

	coalesce(
		try_convert(datetime2 , InvoiceDate , 120),
		try_convert(datetime2 , InvoiceDate , 105)
	) as InvoiceDate,
	try_convert(decimal(10,2) , Price) as Price,
	customer_ID , Country , '2010-2011' as SourceSheet
from dbo.[year 2010-2011];

-- confirm the conversion worked cleanily 

select 
	count(*) as Total_rows 
	from dbo.RetailCombined;
select 
	count(*) as Failed_Dates
	from dbo.RetailCombined 
	where InvoiceDate is null;
select 
	count(*) as Failed_Price
	from dbo.RetailCombined
	where Price is null;

-- check 1 -- missing customer ID 

select count(*) as MIssing_CustomerID
from dbo.RetailCombined where Customer_ID is null;

-- check 2 -- Negative or zero quantity 

select count(*) as Negative_Qty
from dbo.RetailCombined where Quantity <=0;

-- check 3 -- Missing description 

select count(*) as Missing_Description 
from dbo.RetailCombined
where Description is null;

-- check 4 -- Exact duplicate rows 

select Invoice , StockCode , Description , Quantity , InvoiceDate , Price , Customer_ID , Country ,
	count(*) AS ExactDuplicateCount
from dbo.RetailCombined
group by Invoice , StockCode , Description , Quantity , InvoiceDate ,Price , Customer_ID , Country
having count(*) > 1;

-- Deduplicate and produce the final cleaned table 

with deduped as (
	select * ,
		row_number() over (
			partition by Invoice , StockCode , Description , Quantity , InvoiceDate ,Price , Customer_ID , Country
			order by (select null)
		) as RowNum
	from dbo.RetailCombined
)
select Invoice , StockCode , Description , Quantity , InvoiceDate , Price , Customer_ID , Country , SourceSheet
into dbo.RetailCleaned
from deduped
where RowNum = 1;

select * 
from dbo.RetailCleaned ;
