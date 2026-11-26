# Olist Marketplace: Delivery Reliability & Customer Experience

**An independent SQL business case study | MySQL 8 · Excel · Power Query · AI-assisted reporting**  
**Dataset:** [Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (historical, anonymized data from 2016–2018)

> **Business question:** Where do deliveries miss their promised dates, how does this relate to customer experience, and what should management investigate first?

## Executive Summary

I analyzed **99,441 historical orders** across **9 relational tables** to examine delivery reliability, seller and location patterns, customer reviews, and freight charges. Of **96,470 delivered orders with usable dates**, **6,534 arrived after their estimated delivery date** — a **6.77% late-delivery rate**.

The problem was not evenly distributed. **Rio de Janeiro (RJ)** had a **12.11% late rate**, while **São Paulo (SP)** had the highest number of late orders (**1,820**). Late deliveries were also associated with much lower customer ratings: **2.27/5 versus 4.29/5** for on-time deliveries.

**My recommendation:** Investigate high-delay routes and handoff processes, especially in RJ, before offering blanket discounts or blaming sellers.

## What I Did

1. **Prepared the data:** Inspected CSV files, designed a MySQL database, imported all 9 tables, and reconciled record counts.
2. **Built the analysis:** Used JOINs, CTEs, `CASE`, aggregations, date functions, and window functions to analyze delivery by geography, seller, review score, and freight band.
3. **Validated the results:** Checked missing timestamps, duplicate IDs, orphan relationships, review coverage, and JOIN-related financial overstatement.
4. **Translated findings into actions:** Used AI to assist with explanations and recommendations, while keeping numbers grounded in verified SQL results.

**Metric definition:** Late means `DATE(actual_delivery) > DATE(estimated_delivery)`. Eight delivered orders without actual delivery timestamps were excluded from time-based KPIs, not deleted from the dataset.

## Key Findings

| Finding | Evidence | Business meaning |
|---|---|---|
| **Overall reliability** | **6,534 / 96,470 late (6.77%)** | Baseline for delivery improvement |
| **RJ needs attention** | **1,495 late / 12,350 orders (12.11%)** | High late rate and **13.52 average days late** among delayed RJ orders |
| **SP drives volume** | **1,820 late orders (4.49% late rate)** | More late orders in absolute numbers, despite lower rate |
| **Customer satisfaction gap** | **4.29/5 on-time vs 2.27/5 late** | Delivery timeliness strongly associated with review scores |
| **Poor customer ratings** | **9.23% on-time vs 62.36% late** | Poor-rating rate much higher among reviewed late orders |
| **Freight is not a guarantee** | **6.15% late** for freight < R$20 vs **8.57%** for freight ≥ R$50 | Higher freight did not mean better observed timeliness |

**Further detail:** SP and RJ together contributed **50.73% of late orders**. Among cities with at least 100 eligible deliveries, **Maceió (AL)** had a **27.12% late rate** (64 of 236 orders). Seller results were treated as investigation leads, not proof of seller fault.

### An important SQL quality finding

Joining raw `orders`, `order_items`, and `order_payments` produced **115,030 rows from 96,470 distinct orders**. A naive JOIN-and-SUM inflated item-price totals by **R$592,465.57** and payment totals by **R$4,353,698.67**. I verified the safer approach: **aggregate each child table at order level before joining**.

*These figures demonstrate an incorrect-query risk — not money lost by Olist or recognized business revenue.*

## Recommended Actions

| Priority | What management should do | How to measure it |
|---|---|---|
| **1 — Investigate RJ** | Review carrier routes, pickup/handoff timing, and promise-date accuracy | Late rate, late count, days past promise |
| **2 — Target hotspots** | Examine high-delay seller-to-destination combinations before assigning responsibility | Route-level reliability with adequate sample sizes |
| **3 — Test an intervention** | Pilot alerts/escalation for orders approaching their promised date | Compare delivery and review KPIs against a suitable control |
| **4 — Review freight** | Compare similar routes, weights, and geographies before changing prices | Within-segment late rates and customer outcomes |

**Decision principle:** The data identifies *where to investigate*, not *why delays happened*. Carrier-level logs and a controlled pilot would be needed to confirm causes and measure improvement.

## Data Quality & Honest Limitations

- **9 tables imported**, totaling **1,550,922 rows across tables** (not unique orders); key source counts and core KPI calculations were reconciled.
- **8** delivered orders lacked actual delivery dates; **6** canceled orders had delivery timestamps. Raw records were retained and exceptions documented.
- Review comparisons used the **order-level average review score**; “poor rating” means an average score **≤ 2**. **646 eligible orders** had no matching reviews.
- This is a **historical, independent portfolio analysis**, not work commissioned by Olist. No carrier root-cause data, causal experiment, predictive AI model, or proven savings were available. Monthly trend conclusions were not finalized from independently validated corrected results.

## 30-Second Interview Explanation

> “I built an end-to-end MySQL project on Olist's public marketplace data. I imported and validated nine tables, then examined delivery performance by location, sellers, customer ratings, and freight. The overall late rate was 6.77%, but RJ performed worse at 12.11%. Late deliveries were associated with much poorer customer reviews. I also caught a JOIN issue that could heavily overstate financial totals. My recommendation was targeted operational investigation and a measurable pilot, rather than assuming the cause.”

**Portfolio takeaway:** I can move from raw multi-table data to **reliable SQL analysis, business interpretation, and evidence-based recommendations**.
