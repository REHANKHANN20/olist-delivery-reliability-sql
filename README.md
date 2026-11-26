# Olist Marketplace | Delivery Reliability & Customer Experience

**An end-to-end SQL business analytics project using real, anonymized e-commerce data**

**MySQL 8 · Data Modeling · Data Quality · Advanced SQL · Operations Analytics · AI-Assisted Reporting**

> **The business question:** Where do orders miss their promised delivery dates, how does this relate to customer satisfaction, and which operational issues should a marketplace investigate first?

I built this project to go beyond writing SQL queries: **turning raw multi-table data into verified business findings and actionable investigation priorities.**

---

## Project at a Glance

| 99,441 | 96,470 | 6.77% | 9 |
|:---:|:---:|:---:|:---:|
| Historical orders | Delivered orders with usable dates | Late-delivery rate | Relational data tables |

**Dataset:** [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)  
**Period covered:** Historical records from 2016–2018  
**Project type:** Independent portfolio case study — not an official Olist engagement

## The Business Challenge

A marketplace can deliver most orders successfully and still have serious reliability problems in specific locations or order segments. I explored four connected questions:

1. **Where are deliveries late?** Compare overall performance with city, state, and seller-associated patterns.
2. **How does timeliness relate to reviews?** Compare customer ratings for on-time and late orders.
3. **Do higher freight charges correspond to better service?** Compare delivery outcomes across order-level freight bands.
4. **Can management trust the SQL numbers?** Identify missing records, invalid relationships, and JOIN-related aggregation errors.

## Key Findings

| Finding | Verified result | Business interpretation |
|---|---|---|
| **Overall performance** | **6,534 of 96,470** eligible orders late (**6.77%**) | Establishes a delivery-reliability baseline |
| **Rio de Janeiro (RJ)** | **1,495 late / 12,350 orders** (**12.11%**) | Priority geography for investigating reliability and delay severity |
| **São Paulo (SP)** | **1,820 late orders**, **4.49%** late rate | Largest absolute late-order volume among states |
| **Average customer rating** | **4.29/5** on-time vs **2.27/5** late | Strong *association* between timeliness and customer satisfaction |
| **Poor-rating rate** | **9.23%** on-time vs **62.36%** late | Low ratings are much more common among reviewed late orders |
| **Freight segments** | **6.15%** late for freight < R$20 vs **8.57%** for freight ≥ R$50 | Higher freight does not guarantee more reliable delivery |

**Why geography matters:** SP and RJ together account for **50.73% of the 6,534 late orders**, but they call for different investigations: SP has more late orders in absolute terms; RJ has a substantially higher late rate. Among RJ's late orders, the average delay beyond the promised date was **13.52 calendar days**.

**Customer experience insight:** The poor-rating comparison uses each order's *average review score*, with **≤ 2/5** classified as poor. The analysis covers reviewed orders only, not all customers.

### An Important Technical Finding: JOIN Fan-Out

One of the most valuable lessons from the project was how easily a plausible SQL query can produce misleading financial totals.

For **96,470** distinct eligible orders, directly joining `orders` → `order_items` → `order_payments` produced **115,030 rows**. Naively summing after that JOIN caused:

| Metric | Correct separate aggregation | Naive multi-table JOIN | Overstatement |
|---|---:|---:|---:|
| Item-price total | R$13,220,248.93 | R$13,812,714.50 | **R$592,465.57** |
| Payment-value total | R$15,421,082.85 | R$19,774,781.52 | **R$4,353,698.67** |

**Solution:** Aggregate order items and payments **separately at the required grain** before combining them. These are *query-induced overstatements in a test calculation*, **not financial losses suffered by Olist**.

## How I Built It

**01 — Understand the data.** Examined nine CSV files, their columns, identifiers, and one-to-many relationships.

**02 — Design the database.** Created the `olist_sql_project` MySQL schema with nine related tables, suitable data types, and applicable keys.

**03 — Import & audit.** Migrated from a slow import wizard to `LOAD DATA LOCAL INFILE`; reconciled **1,550,922 records across tables** and investigated import edge cases.

**04 — Analyze with SQL.** Used CTEs, JOINs, `CASE`, conditional aggregation, `DATE`/`DATEDIFF`, `HAVING`, and `LAG()`/window functions.

**05 — Validate independently.** Cross-checked order totals, delivery KPIs, review coverage, and the effect of one-to-many JOINs.

**06 — Recommend action.** Used AI to assist with drafting and communicating recommendations, while grounding the quantitative claims in SQL outputs.

### Core KPI Definition

A delivered order is considered **late** if its **actual delivery calendar date** is later than its **estimated delivery calendar date**. Same-day delivery is treated as on time, even if the actual timestamp is after midnight.

```sql
SELECT
    COUNT(*) AS eligible_delivered_orders,
    SUM(
        CASE WHEN DATE(order_delivered_customer_date) >
                  DATE(order_estimated_delivery_date)
             THEN 1 ELSE 0 END
    ) AS late_orders,
    ROUND(
        100.0 * SUM(
            CASE WHEN DATE(order_delivered_customer_date) >
                      DATE(order_estimated_delivery_date)
                 THEN 1 ELSE 0 END
        ) / NULLIF(COUNT(*), 0), 2
    ) AS late_delivery_rate_pct
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL;
```

**Validated output:** 96,470 eligible orders · 6,534 late · **6.77% late rate**.

## Business Recommendations

| Priority | Proposed next step | KPI to monitor |
|---|---|---|
| **1. Investigate RJ** | Examine route, carrier, dispatch, and promised-date performance | Late rate, late-order count, average days late |
| **2. Focus on high-impact corridors** | Compare seller-to-destination combinations, including SP's high-volume routes | Volume-weighted late deliveries |
| **3. Pilot targeted interventions** | Test proactive alerts or escalations for orders nearing their promise date | Late-delivery rate and subsequent review scores |
| **4. Understand freight differences** | Compare similar weight, distance, destination, and product segments | Like-for-like late rates |

**Decision rule:** Observed relationships do **not** prove why delays happen. I would not recommend blanket discounts or seller penalties without operational evidence and a measured pilot.

## Repository Contents

```text
├── README.md                          # Start here
├── 00_Project_Roadmap.md
├── 01_Business_Problem.md
├── 02_Dataset_Understanding.md
├── 03_Raw_CSV_Audit.md
├── 03_Data_Quality_Checks.sql
├── 04_Database_Tables.sql
├── 05_Bulk_Import_Olist.sql
├── 05_Data_Import_Notes.md
├── 06_SQL_Analysis.sql
├── 07_Validation_Queries.sql
├── 08_AI_Assisted_Insights.md
├── 09_Final_Business_Case_Study.md
└── 11_Interview_Explanation.md       # Optional interview notes
```

**Recommended reading:** [Business problem](01_Business_Problem.md) → [SQL analyses](06_SQL_Analysis.sql) → [Validation](07_Validation_Queries.sql) → [Final business case study](09_Final_Business_Case_Study.md).

> The repository should contain the **executed SQL and project documentation**, not just placeholder filenames. Raw CSVs are not required in GitHub; download them from the original Kaggle source and follow its applicable usage terms. The local `Olist_Raw_Data/` directory can remain excluded from version control.

## How to Reproduce the Analysis

1. Install **MySQL 8.x** and MySQL Workbench (or another compatible SQL client).
2. Download and extract the [Olist dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce).
3. Run [`04_Database_Tables.sql`](04_Database_Tables.sql) to create the schema.
4. Review [`05_Data_Import_Notes.md`](05_Data_Import_Notes.md), update **local CSV paths**, and run [`05_Bulk_Import_Olist.sql`](05_Bulk_Import_Olist.sql) using a trusted local bulk-import configuration.
5. Run [`03_Data_Quality_Checks.sql`](03_Data_Quality_Checks.sql) and reconcile the imported counts **before** trusting the results.
6. Execute [`06_SQL_Analysis.sql`](06_SQL_Analysis.sql) and [`07_Validation_Queries.sql`](07_Validation_Queries.sql). Compare your output with the documented KPI definitions and findings.

**Do not blindly rerun bulk imports into already-populated tables:** Primary-key conflicts or duplicated records can affect results.

## Data Quality & Scope

- **8** orders marked `delivered` have no recorded customer delivery timestamp; they are retained but excluded from delivery-time KPIs.
- **6** orders marked `canceled` still have a customer delivery timestamp; the underlying reason is unknown.
- **646** eligible delivered orders have no matching review; review-based comparisons use the reviewed subset.
- Seller analysis uses **single-seller orders** with at least **30 eligible deliveries** per seller. It is an investigation shortlist, not a fault attribution.
- The dataset is **historical and observational**. No causality, predictive model, verified financial savings, or live operational access is claimed.
- Some extended checks (such as exhaustive review-text parsing and an independently signed-off corrected monthly trend) remain outside the verified findings presented here.

## What This Project Demonstrates

**SQL skills:** Multi-table relational modeling · CTEs · JOIN-grain control · conditional aggregates · window functions · data-quality queries · reconciliation

**Business skills:** Defining KPIs · distinguishing rate from volume · prioritizing operational issues · reviewing assumptions · writing evidence-based recommendations

**Bottom line:** I used SQL not just to extract data, but to **make the numbers defensible and explain what a business should investigate next**.

---

**Source credit:** [Olist — Brazilian E-Commerce Public Dataset (Kaggle)](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). This analysis is an **independent educational/portfolio project**, not affiliated with or endorsed by Olist.
