/*
===============================================================================
Quality Checks & inseting
===============================================================================
Script Purpose:
    This script performs various quality checks for data consistency, accuracy, 
    and standardization across the 'silver' layer. It includes checks for:
    - Null or duplicate primary keys.
    - Unwanted spaces in string fields.
    - Data standardization and consistency.
    - Invalid date ranges and orders.
    - Data consistency between related fields.

Usage Notes:
    - Run these checks after data loading Silver Layer.
    - Investigate and resolve any discrepancies found during the checks.
===============================================================================
*/

-- ====================================================================
-- Checking 'silver.crm_cust_info'
-- ====================================================================
-- Check for NULLs or Duplicates in Primary Key
-- Expectation: No Results


--check for nulls or duplicates in primary key 
 select cst_id,
 count(*)
 from [bronze].[crm_cust_info]
 group by cst_id
 having count(*)>1 or cst_id is null
  
select * from bronze.crm_cust_info
where cst_id=29466 -- replicated 3 times 

select * from(
select *,
row_number() over (partition by cst_id order by cst_create_date desc) as flag_last
from  [bronze].[crm_cust_info]
where cst_id is not null
)t where flag_last =1 

-- Quality check for unwanted values 
--1 Spaces 

select cst_firstname
from bronze.crm_cust_info
where cst_firstname != trim (cst_firstname)

select cst_lastname
from bronze.crm_cust_info
where cst_lastname != trim (cst_lastname)

select 
cst_id,
cst_key,
 trim(cst_firstname)as cst_firstname ,
trim(cst_lastname)as cst_lastname ,
cst_marital_status,
cst_gndr,
cst_create_date
from(
select *,
row_number() over (partition by cst_id order by cst_create_date desc) as flag_last
from  [bronze].[crm_cust_info]
where cst_id is not null
)t where flag_last =1 


--standarization and consistancy
select distinct(cst_gndr)
from bronze.crm_cust_info


select distinct(cst_marital_status)
from bronze.crm_cust_info

--------------------inserting silver.crm_cust_info into silver layer 
print '>> truncating Table :silver.crm_cust_info'
truncate table silver.crm_cust_info;
Insert Into silver.crm_cust_info(cst_id,cst_key,cst_firstname,cst_lastname,cst_gndr,cst_marital_status,cst_create_date)
select 
cst_id,
cst_key,
 trim(cst_firstname)as cst_firstname ,
trim(cst_lastname)as cst_lastname ,


case when upper(cst_marital_status)='S' then 'Single'
when upper(cst_marital_status)='M' then 'Married'
else 'n/a'
end cst_marital_status,


case when upper(cst_gndr)='F' then 'Female'
when upper(cst_gndr)='M' then 'Male'
else 'n/a'
end cst_gndr,
cst_create_date
from(
select *,
row_number() over (partition by cst_id order by cst_create_date desc) as flag_last
from  [bronze].[crm_cust_info]
where cst_id is not null
)t where flag_last =1 

--check in silver 
select * from silver.crm_cust_info

 select prd_id,
 count(*)
 from [bronze].crm_prd_info
 group by prd_id
 having count(*)>1 or prd_id is null


 ---------------------------inserting silver.crm_prd_info into silver layer
 print '>> truncating Table :silver.crm_prd_info'
truncate table silver.crm_prd_info;
insert into silver.crm_prd_info(
  prd_id,
    cat_id,
    prd_key,
    prd_nm,
    prd_cost,
    prd_line,
    prd_start_dt,
    prd_end_dt
)
select 
prd_id,
replace(SUBSTRING(prd_key , 1,5),'-','_') as cat_id,
SUBSTRING(prd_key,7,len(prd_key)) as prd_key,
case when upper(trim(prd_line))='M'then 'Mountain'
 when upper(trim(prd_line))='R'then 'Road'
 when upper(trim(prd_line))='S'then 'Other Sales'
 when upper(trim(prd_line))='T'then 'Touring'
 else 'n/a'
end as prd_line,
isnull(prd_cost,0) as prd_cost,
prd_nm,
prd_start_dt,
dateadd(day,-1,lead(prd_start_dt)over(partition by prd_key order by prd_start_dt)) as prd_end_dt
from bronze.crm_prd_info 
--where replace(SUBSTRING(prd_key , 1,5),'-','_')  not in 
--(select distinct id from bronze.erp_PX_CAT_G1V2)




select sls_prd_key from bronze.crm_sales_details

-- check for unwanted spacec
select prd_nm
from silver.crm_prd_info
where prd_nm != trim(prd_nm)

-- check nulls or negative numbers
select prd_cost
from silver.crm_prd_info
where prd_cost <0  or prd_cost is null
--
select distinct (prd_line)
from silver.crm_prd_info
--check for invalid date orders
select * from 
silver.crm_prd_info
where prd_end_dt <prd_start_dt

select * from silver.crm_prd_info

-------------------------------------------------------------
-- inserting silver.crm_sales_details into silver layer

print '>> truncating Table :silver.crm_sales_details'
truncate table silver.crm_sales_details;
insert into silver.crm_sales_details(
sls_ord_num ,
sls_prd_key ,
sls_cust_id ,
sls_order_dt ,
sls_ship_dt ,
sls_due_dt ,
sls_sales ,
sls_quantity ,
sls_price 
)
select 
sls_ord_num,
sls_prd_key,
sls_cust_id,
case when sls_order_dt =0 or len(sls_order_dt) !=8 then null
else cast(cast(sls_order_dt as varchar) as date) 
end as sls_order_dt,

case when sls_ship_dt =0 or len(sls_ship_dt) !=8 then null
else cast(cast(sls_ship_dt as varchar) as date) 
end as sls_ship_dt,

case when sls_due_dt =0 or len(sls_due_dt) !=8 then null
else cast(cast(sls_due_dt as varchar) as date) 
end as sls_due_dt,
sls_quantity,
case when sls_sales is null or sls_sales <=0 or
sls_sales != sls_quantity * abs(sls_price)
then sls_quantity * abs(sls_price)
else sls_sales
end as sls_sales,
case when sls_price is null or sls_price <=0 
then sls_sales /nullif(sls_quantity ,0)
else sls_price
end as sls_price
from bronze.crm_sales_details


-- Quality check  and cleaning before inserting 
select nullif(sls_due_dt,0) sls_due_dt
from bronze.crm_sales_details
where sls_due_dt <=0 or len(sls_due_dt) !=8

-- invalid date order 
-- business rules (total sales= quality * price) 
select distinct sls_sales as ols_sales,
sls_quantity as old_quantity,
sls_price as old_price,
case when sls_sales is null or sls_sales <=0 or
sls_sales != sls_quantity * abs(sls_price)
then sls_quantity * abs(sls_price)
else sls_sales
end as sls_sales,
case when sls_price is null or sls_price <=0 
then sls_sales /nullif(sls_quantity ,0)
else sls_price
end as sls_price
from bronze.crm_sales_details


select * from silver.crm_sales_details

----------------------------------------------ERP-------------------------------------------------

---inserting silver.erp_CUST_AZ12 into silver layer
print '>> truncating Table :silver.erp_CUST_AZ12'
truncate table silver.erp_CUST_AZ12;
Insert into silver.erp_CUST_AZ12(
cid,bdate,gen
)
select 
case when cid like 'NAS%' then SUBSTRING(cid,4,len(cid))
else cid
end cid ,
case when bdate > getdate() then null 
else bdate
end as bdate,
case when upper(trim(gen)) in ('F','FEMALE') then 'Female'
when upper(trim(gen)) in ('M','MALE') then 'Male'
else 'n/a'
end as gen
from bronze.erp_cust_az12


-- quality check

select distinct 
bdate 
from bronze.erp_CUST_AZ12
where bdate<'1924-01-01' or bdate>getdate()


---inserting silver.erp_loc_a101 into silver layer
print '>> truncating Table :silver.erp_loc_a101'
truncate table silver.erp_loc_a101;
insert into silver.erp_loc_a101(cid,cntry)
select 
replace(cid,'-','') cid,
case when trim(cntry)='DE' then 'Germany'
when trim(cntry) in ('US','USA') then 'United States'
when trim(cntry)='' or cntry is null then 'n/a'
else trim (cntry)
end as cntry
from bronze.erp_loc_a101

-- standarization
--select distinct cntry 
--from bronze.erp_loc_a101

select * from silver.erp_loc_a101
-------------------------------------erp_PX_CAT_G1V2 Table----------------------------

---inserting erp_PX_CAT_G1V2 into silver layer
print '>> truncating Table :erp_PX_CAT_G1V2'
truncate table silver.erp_PX_CAT_G1V2;
insert into silver.erp_PX_CAT_G1V2(
id,cat,subcat,MAINTENANCE
)
select 
id,
cat,
subcat,
maintenance
from bronze.erp_PX_CAT_G1V2


-- Quality check
select * from bronze.erp_PX_CAT_G1V2
where cat != trim(cat) or subcat != trim(subcat) or 
MAINTENANCE != trim(MAINTENANCE)

select * from silver.erp_PX_CAT_G1V2
