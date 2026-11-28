/*
======================================================================================================================================================================
DDL script : Create bronze layer
======================================================================================================================================================================
Script purpose :
this script creates tables in 'bronze' Schema,dropping existing tables .
if they exists.
run the script to re-define the DDl structure of 'bronze' table.
=======================================================================================================================================================================
*/


use Datawarehouse;
go
create schema bronze
go
create schema silver
go
create schema gold


-- CRM
create table bronze.crm_cust_info(
cst_id int,cst_key nvarchar(50),cst_firstname nvarchar(50),
cst_lastname nvarchar(50),
cst_marital_status nvarchar(50),
cst_gndr nvarchar(50),
cst_create_date Date
)

create table bronze.crm_prd_info(
prd_id int,
prd_key nvarchar(50),prd_nm nvarchar(50),
prd_cost int,prd_line nvarchar(50)
,prd_start_dt date,
prd_end_dt date

)


create table bronze.crm_sales_details(
sls_ord_num nvarchar(50),
sls_prd_key nvarchar(50),
sls_cust_id int,
sls_order_dt INT,
sls_ship_dt int,
sls_due_dt int,
sls_sales int,
sls_quantity int
,sls_price int
)
----------------------------------------------------------------------------------------------------------------------------------------------------
--ERP

create table bronze.erp_CUST_AZ12(
CID nvarchar(50),
BDATE date,
GEN nvarchar(50)
)

create table bronze.erp_LOC_A101(
CID nvarchar(50),
CNTRY nvarchar(50)
)

create table bronze.erp_PX_CAT_G1V2(
ID nvarchar(50),
CAT nvarchar(50),
SUBCAT nvarchar(50),
MAINTENANCE nvarchar(50)

)

------------------------------------------------------------------------------------------------------------------------------------------
-- Store procedure
create or alter procedure bronze.load_bronze as
declare @start datetime , @end datetime ,@batch_start_time datetime,@batch_end_time datetime ;
begin
	begin try
		print '___________________________________________________'
		print 'Loading bronze layer'

		print '--Loading CRM Tables--'
		-- bulk insert 
		set @batch_start_time=getdate()
		set @start = getdate()
		truncate table bronze.crm_cust_info; --full load --> truncate then  load 
		bulk insert bronze.crm_cust_info
		from 'D:\تدريب ميداني\datasets\source_crm\cust_info.csv'
		with(
		firstrow=2,
		fieldterminator=',',
		tablock
		)
		set @end =getdate() 
		print '>> Load duration' + cast(datediff(second,@start,@end) as nvarchar) + ' Seconds';
		--select * from[bronze].[crm_cust_info]
		set @start = getdate()
		truncate table bronze.crm_prd_info; --full load --> truncate then  load 
		bulk insert [bronze].[crm_prd_info]
		from 'D:\تدريب ميداني\datasets\source_crm\prd_info.csv'
		with(
		firstrow=2,
		fieldterminator=',',
		tablock
		)
		set @end =getdate() 
		print '>> Load duration' + cast(datediff(second,@start,@end) as nvarchar) + ' Seconds';

		--select * from [bronze].[crm_prd_info]
		set @start = getdate()
		truncate table bronze.crm_sales_details; --full load --> truncate then  load 
		bulk insert [bronze].[crm_sales_details]
		from 'D:\تدريب ميداني\datasets\source_crm\sales_details.csv'
		with(
		firstrow=2,
		fieldterminator=',',
		tablock
		)
		set @end =getdate() 
		print '>> Load duration' + cast(datediff(second,@start,@end) as nvarchar) + ' Seconds';

		--select * from [bronze].[crm_sales_details]
		print '--Loading ERP Tables--'

		set @start = getdate()
		truncate table [bronze].[erp_CUST_AZ12]; --full load --> truncate then  load 
		bulk insert [bronze].[erp_CUST_AZ12]
		from 'D:\تدريب ميداني\datasets\source_erp\CUST_AZ12.csv'
		with(
		firstrow=2,
		fieldterminator=',',
		tablock
		)
		set @end =getdate() 
		print '>> Load duration' + cast(datediff(second,@start,@end) as nvarchar) + ' Seconds';

		--select * from [bronze].[erp_CUST_AZ12]
		set @start = getdate()
		truncate table [bronze].[erp_LOC_A101]; --full load --> truncate then  load 
		bulk insert [bronze].[erp_LOC_A101]
		from 'D:\تدريب ميداني\datasets\source_erp\LOC_A101.csv'
		with(
		firstrow=2,
		fieldterminator=',',
		tablock
		)
		set @end =getdate() 
		print '>> Load duration' + cast(datediff(second,@start,@end) as nvarchar) + ' Seconds';

		--select * from [bronze].[erp_LOC_A101]
		set @start = getdate()
		truncate table [bronze].[erp_PX_CAT_G1V2]; --full load --> truncate then  load 
		bulk insert [bronze].[erp_PX_CAT_G1V2]
		from 'D:\تدريب ميداني\datasets\source_erp\PX_CAT_G1V2.csv'
		with(
		firstrow=2,
		fieldterminator=',',
		tablock
		)
		set @end =getdate() 
		print '>> Load duration' + cast(datediff(second,@start,@end) as nvarchar) + ' Seconds';

		--select * from [bronze].[erp_PX_CAT_G1V2]
		set @batch_end_time=getdate()
	end try
		begin catch
			print '==============================================='
			print 'Error Occured while loading tables into Bronze Layer'
			print 'Error Message ' + Error_message()
			print 'Error Message ' + cast(Error_number ()as nvarchar)
			print 'Error Message ' + cast(Error_State ()as nvarchar)
			print '==============================================='
			
		end catch
		print '>> Total load Duration of bronze ' + cast(datediff(second,@batch_start_time,@batch_end_time) as nvarchar) + ' Seconds'
end;


exec bronze.load_bronze

