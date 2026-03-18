# RFM Customer Segmentation Analysis (SQL + Power BI)

## 📌 Project Overview

This project focuses on performing **RFM (Recency, Frequency, Monetary) analysis** using SQL Server and visualizing the results in Power BI. The goal is to segment customers based on their purchasing behavior and identify high-value customers, at-risk users, and engagement opportunities.

The workflow includes:

* Data ingestion from monthly CSV sales files
* Data transformation and aggregation in SQL Server
* RFM scoring and segmentation
* Dashboard creation in Power BI for business insights

---

## 📂 Dataset

* Source: Monthly sales CSV files (`sales202501` to `sales202512`)
* Fields:

  * `customerid`
  * `orderdate`
  * `ordervalue`

---

## ⚙️ Data Processing Steps

### 1. Data Consolidation

All monthly sales tables were combined into a single table:

* `sales_2025`
* Used `UNION ALL` to append data efficiently

```sql
select * into sales_2025
from sales202501 
union all select * from sales202502
union all select * from sales202503
-- continued for all months
union all select * from sales202512
```

---

### 2. RFM Metric Calculation

Created a SQL view (`rfm_metrics`) to compute:

* **Recency** → Days since last purchase
* **Frequency** → Number of orders
* **Monetary** → Total spending

```sql
with rfm as (
    select 
        customerid,
        max(orderdate) as last_order_date,
        datediff(day, max(orderdate), getdate()) as recency,
        count(*) as frequency,
        sum(ordervalue) as monetary
    from sales_2025
    group by customerid
)
select * from rfm
```

---

### 3. Ranking Customers

Used window functions:

* `RANK()` for ordering customers by each metric
* Lower recency = better
* Higher frequency & monetary = better

```sql
select
    *,
    rank() over(order by recency asc) as r_rank,
    rank() over(order by frequency desc) as f_rank,
    rank() over(order by monetary desc) as m_rank
from rfm
```

---

### 4. Scoring (Deciles)

Used `NTILE(10)` to assign scores:

* Scores range from **1 (worst) to 10 (best)**
* Created view: `rfm_scores`

```sql
select 
    *,
    ntile(10) over (order by r_rank desc) as r_score,
    ntile(10) over (order by f_rank desc) as f_score,
    ntile(10) over (order by m_rank desc) as m_score
from rfm_metrics
```

---

### 5. Total RFM Score

Calculated overall score:

* `rfm_total_score = r_score + f_score + m_score`
* Range: **3 to 30**
* Stored in: `rfm_total_scores`

```sql
select
    customerid,
    recency,
    frequency,
    monetary,
    (r_score + f_score + m_score) as rfm_total_score
from rfm_scores
```

---

### 6. Customer Segmentation

Final segmentation logic:

* Champions (28–30)
* Loyal VIPs (24–27)
* Potential Loyalists (20–23)
* Promising (16–19)
* Engaged (12–15)
* Requires Attention (8–11)
* At Risk (4–7)
* Lost/Inactive (<4)

```sql
case  
    when rfm_total_score >= 28 then 'Champions'
    when rfm_total_score >= 24 then 'Loyal VIPs'
    when rfm_total_score >= 20 then 'Potential Loyalists'
    when rfm_total_score >= 16 then 'Promising'
    when rfm_total_score >= 12 then 'Engaged'
    when rfm_total_score >= 8 then 'Requires Attention'
    when rfm_total_score >= 4 then 'At Risk'
    else 'Lost/Inactive'
end as rfm_segment
```

Output table:

* `rfm_segmented_customers`

---

## 📊 Power BI Dashboard

<img src="powerbi.png" width="800" style="border-radius: 12px;" />

The dashboard includes:

* Total number of customers
* Distribution of customers across segments
* Detailed customer-level RFM metrics
* Interactive filtering for analysis

### Key Insights:

* Majority of customers fall into **Engaged and Promising segments**
* Smaller group of **Champions**, indicating high-value customers
* Presence of **At Risk and Lost customers**, highlighting retention opportunities

---

## 📎 Conclusion

This project demonstrates how SQL and BI tools can be used together to transform transactional data into meaningful customer insights. RFM segmentation provides a strong foundation for targeted marketing, retention strategies, and business growth.

---
