create database rfm_analysis;

-- Step 1: Append all monthly sales tables together
select * into sales_2025
from sales202501 
union all select * from sales202502
union all select * from sales202503
union all select * from sales202504
union all select * from sales202505
union all select * from sales202506
union all select * from sales202507
union all select * from sales202508
union all select * from sales202509
union all select * from sales202510
union all select * from sales202511
union all select * from sales202512

select * from sales_2025

-- Step 2: Calculate recency, frequency, monetary ranks (Combine view with CTEs)
create view rfm_metrics as 
with cte_current_date as (
	select cast(getdate() as date) as analysis_date -- todays' date
),
rfm as (
	select 
		customerid,
		max(orderdate) as last_order_date, -- last order date
		datediff(day, max(orderdate), (select analysis_date from cte_current_date)) as recency, -- days since last order
		count (*) as frequency, -- # of orders
		sum(ordervalue) as monetary -- total spending
		from sales_2025
		group by customerid
) 
select
	*,
	rank() over(order by recency asc) as r_rank, -- smallest the rank is the recent order date is
	rank() over(order by frequency desc) as f_rank, -- biggest the rank is the # of order is greatest
	rank() over(order by monetary desc) as m_rank --  -- biggest the rank is the total spending is greatest
from rfm

select * from rfm_metrics order by r_rank asc

-- Step 3: Assinging deciles (10=best, 1=worst)
create view rfm_scores as
select 
	*,
	ntile(10) over (order by r_rank desc) as r_score, -- rank 1 is 10 and last rank is 1
	ntile(10) over (order by f_rank desc) as f_score, -- rank 1 is 10 and last rank is 1
	ntile(10) over (order by m_rank desc) as m_score  -- rank 1 is 10 and last rank is 1
from rfm_metrics

select * from rfm_scores order by f_rank asc

-- Step 4: Total Score
create view rfm_total_scores as
select
	customerid,
	recency,
	frequency,
	monetary,
	r_score,
	f_score,
	m_score,
	(r_score+f_score+m_score) as rfm_total_score -- Min:3, Max:30
from rfm_scores

select * from rfm_total_scores order by rfm_total_score desc

-- Step 5: BI ready rfm segements table
select 
	*,
	case  
		when rfm_total_score >=28 then 'Champions'
		when rfm_total_score >=24 then 'Loyal VIPs'
		when rfm_total_score >=20 then 'Potential Loyalists'
		when rfm_total_score >=16 then 'Promising'
		when rfm_total_score >=12 then 'Engaged'
		when rfm_total_score >=8 then 'Requires Attention'
		when rfm_total_score >=4 then 'At Risk'
		else 'Lost/Inactive'
	end as rfm_segment
into rfm_segmented_customers
from rfm_total_scores 

select * from rfm_segmented_customers
select rfm_segment, count(*) as [# of Customers] from rfm_segmented_customers group by rfm_segment order by [# of Customers] desc