# Step 08 — AI-Assisted Business Insights & Recommendations

**Project:** Olist Marketplace — Delivery Reliability & Customer Experience Intelligence  
**Database:** `olist_sql_project` (MySQL 8.x)  
**Dataset:** Public historical Olist Brazilian e-commerce data (approximately 2016–2018)  
**Status:** **Completed — evidence-based insights drafted from verified SQL outputs**  
**Prepared:** 26 November 2026  
**Analysis approach:** SQL-first; AI assisted with synthesis and wording, not with inventing results

> **My goal:** Raw SQL output ko useful business decisions mein convert karna. Main sirf yeh nahi batana chahta ki kitne orders late hue; main management ko dikhana chahta hoon *problem kahan concentrated hai, customer experience se kya association hai, aur next investigation kya honi chahiye*. Ye ek **independent portfolio case study** hai, Olist ke liye official consulting assignment nahi.

---

## 1. Executive summary — manager ke liye 60-second version

I analyzed an Olist historical order dataset to understand promised-date delivery reliability, geographic variation, seller associations, review scores, and freight charges. Of **96,470 eligible delivered orders**, **6,534 were delivered after the estimated calendar date**, giving a **6.77% late-delivery rate**. The overall on-time rate was **93.23%**.

Delivery problems were not equally distributed. **Rio de Janeiro (RJ)** recorded **1,495 late orders**, a **12.11% late rate**, and approximately **13.52 calendar days of delay on average among late RJ orders**. **São Paulo (SP)** had a larger absolute late-order volume (**1,820**) but a lower late rate (**4.49%**), so the two states require different investigation priorities.

The customer-experience association was substantial: reviewed **late orders averaged 2.27/5**, versus **4.29/5** for reviewed on-time orders. The share of reviewed orders with an **order-level average review score ≤ 2** was **62.36%** for late orders versus **9.23%** for on-time orders.

**My recommendation:** Start a focused operational diagnostic in high-delay geographies, especially RJ, using shipment-stage logs and promise-date data. Pilot targeted actions and measure their effects instead of immediately applying blanket price discounts or blaming individual sellers. The public dataset shows **associations, not confirmed root causes**.

---

## 2. Data and KPI definitions — what exactly was measured?

| KPI / definition | How I defined it | Why it matters |
|---|---|---|
| Eligible delivered orders | `order_status = 'delivered'`, actual delivery timestamp present, estimated delivery timestamp present | A consistent base for service-level measurement |
| On-time delivery | `DATE(actual_delivery) <= DATE(estimated_delivery)` | Estimated date is treated as an end-of-day promise |
| Late delivery | `DATE(actual_delivery) > DATE(estimated_delivery)` | Same-day deliveries are not incorrectly marked late because of time-of-day |
| Late-delivery rate | Late eligible delivered orders / all eligible delivered orders × 100 | Main reliability KPI |
| Customer review measure | First average all review scores per `order_id`; then analyze order-level average scores | Prevents orders with multiple review rows from dominating results |
| Poor rating | Order-level average review score ≤ 2 | A documented choice, not the same as percentage of individual 1–2 star reviews |
| Freight band | **Low:** < R$20; **Medium:** R$20–<R$50; **High:** ≥ R$50 (total order freight) | Analytical segmentation, not official company pricing tiers |
| Seller analysis | Only one-seller eligible delivered orders; minimum 30 orders per seller | Limits multi-seller attribution ambiguity; does not establish seller fault |

**Coverage:** The orders dataset has **99,441 orders**, of which **96,478** have final status `delivered`. Among these, **8** lack an actual delivery timestamp, leaving **96,470** eligible orders. Those 8 were retained in the raw data and excluded only from timestamp-dependent KPIs.

**SQL grain rule:** An order must be counted once per order-level KPI. Order-item, payment, and review tables can contain multiple rows per order; child records were aggregated before order-level comparison where appropriate.

---

## 3. Verified insights — evidence first, interpretation second

### Insight 01 — Overall delivery performance

| Metric | Verified result |
|---|---:|
| Eligible delivered orders | **96,470** |
| On-time orders | **89,936** |
| Late orders | **6,534** |
| On-time rate | **93.23%** |
| Late rate | **6.77%** |

**What I learned:** Most eligible delivered orders arrived on or before their estimated date. But 6,534 late orders still represent a real improvement opportunity. The 6.77% is **not** a cancellation rate or a rate across all placed orders.

**Management use:** Track late rate over time and by customer destination, with order count alongside percentage.

### Insight 02 — State-level priorities: volume and rate tell different stories

| Customer state | Eligible orders | Late orders | Late rate | Average delay among late orders | Share of all late orders |
|---|---:|---:|---:|---:|---:|
| SP | 40,494 | 1,820 | 4.49% | 8.33 days | 27.85% |
| RJ | 12,350 | 1,495 | 12.11% | 13.52 days | 22.88% |
| MG | 11,354 | 519 | 4.57% | 8.40 days | 7.94% |
| BA | 3,256 | 396 | 12.16% | 12.02 days | 6.06% |
| CE | 1,279 | 176 | 13.76% | 15.18 days | 2.69% |

*Selected states from my SQL output; not a complete state ranking. Average delay is measured as calendar days **only among orders that were late**.*

**My interpretation:**

- **SP** has the largest late-order *volume*, partly because order volume is high. Investigate high-volume corridors and whether improvement here can reduce the most absolute late orders.
- **RJ** is a stronger *reliability/severity* concern: its late rate is much higher than overall, and its late shipments are delayed longer on average.
- **SP + RJ account for 3,315 of 6,534 late orders, or 50.73%.** This is a prioritization signal, not proof that a particular carrier or seller caused the problem.
- **CE** has an even higher late rate in this selected view, but relatively fewer late orders. Small and regional segments should be assessed with sample size, volume, and service context together.

### Insight 03 — City-level hotspots

The city-wise query applied a **minimum 100 eligible delivered orders per city/state**. Among the results:

| Customer city, state | Eligible orders | Late orders | Late rate |
|---|---:|---:|---:|
| Maceió, AL | 236 | 64 | **27.12%** |
| São Gonçalo, RJ | 385 | 83 | **21.56%** |
| Cabo Frio, RJ | 113 | 24 | **21.24%** |
| Nova Friburgo, RJ | 142 | 28 | **19.72%** |
| São Luís, MA | 335 | 65 | **19.40%** |

**My interpretation:** Maceió and selected RJ cities deserve deeper corridor-level inspection. These results are **destination-level descriptive hotspots**; city alone does not identify the reason for delay.

### Insight 04 — High-delay seller associations need cautious handling

I restricted the seller analysis to orders with **exactly one distinct seller**, then retained sellers with at least **30 eligible orders**. Examples from the top results:

| Seller location | Eligible orders | Late orders | Late rate |
|---|---:|---:|---:|
| São José do Rio Preto, SP | 33 | 12 | **36.36%** |
| Ribeirão Preto, SP | 43 | 14 | **32.56%** |
| Foz do Iguaçu, PR | 72 | 22 | **30.56%** |
| Belo Horizonte, MG | 45 | 13 | **28.89%** |

**My interpretation:** This is an *investigation shortlist*, not a seller penalty list. A seller's deliveries may be affected by destination distance, carrier choice, promised dates, or transport network. Some sample sizes are small. Investigate shipping-limit performance and carrier handoff before attributing blame.

### Insight 05 — Late delivery and poor ratings are strongly associated

| Metric | On-time | Late |
|---|---:|---:|
| Eligible delivered orders | 89,936 | 6,534 |
| Reviewed orders | **89,443** | **6,381** |
| Missing reviews | 493 | 153 |
| Average order-level review rating | **4.29 / 5** | **2.27 / 5** |
| Poor rating rate (order avg score ≤ 2) | **9.23%** | **62.36%** |

**My interpretation:** Among orders with reviews, poor ratings were approximately **6.76× as common by rate** in late deliveries. This supports prioritizing delivery reliability as a customer-experience concern.

**Important caveats:**

- **646 eligible delivered orders** had no matching review; review coverage differs between on-time and late groups.
- Review differences are **observational associations**. Product quality, packaging, returns, and other factors can also influence scores.
- The 6.76× comparison is a **ratio of observed rates**, not a causal risk estimate.

### Insight 06 — Higher freight charges do not guarantee better timeliness

| Freight band | Eligible orders | Late orders | Late rate | Avg freight | Avg item/order value |
|---|---:|---:|---:|---:|---:|
| Low (< R$20) | 63,413 | 3,897 | **6.15%** | R$14.27 | R$91.66 |
| Medium (R$20–< R$50) | 26,952 | 2,114 | **7.84%** | R$29.56 | R$186.69 |
| High (≥ R$50) | 6,105 | 523 | **8.57%** | R$81.33 | R$389.24 |

**Reconciliation:** Orders 63,413 + 26,952 + 6,105 = **96,470**; late orders 3,897 + 2,114 + 523 = **6,534**.

**My interpretation:** The high-freight group has a late rate **2.42 percentage points higher** than the low-freight group. Higher freight is also associated with higher item/order value. I **cannot conclude** that paying more causes delay or that lowering delivery fees would improve timeliness. Distance, product size, customer geography and logistics complexity may confound the pattern.

### Insight 07 — JOIN design has a material reporting impact

For the same eligible order set, joining `orders` with both `order_items` and `order_payments` generated **115,030 rows** from **96,470 distinct orders** (**18,560 extra JOIN rows**). The fan-out inflated naïvely computed totals:

| Financial measure | Correct separate aggregation | Naïve multi-child JOIN | Overstatement |
|---|---:|---:|---:|
| Item price total | R$13,220,248.93 | R$13,812,714.50 | **R$592,465.57** |
| Payment value total | R$15,421,082.85 | R$19,774,781.52 | **R$4,353,698.67** |

**My interpretation:** This is an **analytical SQL modeling error demonstration**, not verified money lost by Olist. `item price`, `payment value`, and recognized revenue are different measures. The defensible solution is to aggregate each child table at the correct grain before joining.

### Monthly trend status — keep it honest

I developed a monthly analysis using purchase month, `LAG()` and percentage-point changes. I corrected the late-delivery definition from DATETIME comparison to **DATE-to-DATE comparison**. **The corrected monthly output was not provided and independently reconciled in the current project record**, so I am **not claiming** that performance improved or deteriorated over particular months. Also, `LAG()` compares with the previous available row, which might not be the previous calendar month if a month is missing.

---

## 4. Root-cause hypotheses — NOT confirmed findings

| Observed pattern | Possible explanations to test | Additional evidence needed |
|---|---|---|
| RJ has high late rate and longer delays | Carrier transit problems, difficult routes, dispatch timing, longer promise windows | Carrier IDs, tracking scans, hub timestamps, distance, promised SLA |
| Some sellers show high late rate | Seller prep delay, handoff timing, carrier/service mix, destination mix | Seller ready-to-ship events, shipping-limit adherence, carrier pickup times |
| Late orders receive lower ratings | Late arrival may contribute to dissatisfaction; may overlap with other issues | Review text classification, complaints, packaging/quality/returns flags |
| High freight band has higher late rate | Longer-distance routes, heavier products, complex deliveries | Freight rate basis, item weight/volume, location-to-location distance, carrier tier |
| Monthly performance changes | Seasonality, volume changes, carrier mix, incomplete months | Full monthly results, order volumes, missing months and operational changes |

**Rule:** No single SQL association proves root cause. A plausible explanation stays a **hypothesis** until we find matching operational evidence.

---

## 5. Recommended management actions — prioritized and measurable

| Priority | Action I would propose | Why this action? | Owner to involve | How to measure success |
|---|---|---|---|---|
| **P1** | **Run a focused RJ delivery diagnostic**: review late shipments by route, seller → destination corridor, carrier, handoff and promised window | RJ has 12.11% late rate, 1,495 late orders and high average delay among late orders | Logistics / carrier operations | Eligible late rate, late orders, median/p90 days past promise by corridor |
| **P1** | **Establish a delivery-risk alert / exception queue** for orders approaching the promised date | Preventive follow-up may reduce missed promises or improve customer communication | Operations + customer support | Share of at-risk orders contacted, late rate, support contacts; test versus comparable control group |
| **P2** | **Investigate high-delay seller-route combinations**, avoiding blanket seller penalties | Some seller groups have high observed late rate; cause unverified | Marketplace ops + seller success + carriers | Handoff timeliness, promised-date adherence, late rate with adequate sample sizes |
| **P2** | **Review promise-date accuracy** for high-risk locations and routes | Wrong estimates can create late classifications even if physical transport hasn't changed | Logistics planning + product | Promise accuracy, actual transit time, customer dissatisfaction |
| **P3** | **Analyze high-freight orders with controls** for distance, size and destination before changing pricing | Freight is associated with greater observed late rate, not proven causal | Analytics + pricing + logistics | Within-comparable-segment late rate, freight collected, conversion and margin if available |

**Why I would NOT recommend blanket discounts now:** The analysis does not show delivery fees cause delayed arrivals, and discounts do not directly fix logistics delays. Any discount/compensation policy should have an explicit customer-experience objective and a measurable pilot, not a guessed ROI.

### Suggested pilot design (not yet executed)

- **Pilot area:** Selected RJ routes with sufficient volume, chosen after examining shipment-stage evidence.
- **Test:** Operational exception alerts and faster escalation of at-risk orders.
- **Comparison:** Similar untreated routes/orders or a properly randomized pilot where feasible.
- **Primary KPI:** Late delivery rate based on the documented `DATE(actual) > DATE(estimated)` rule.
- **Secondary KPIs:** Days late, review score, poor-rating rate, operational contacts and incremental cost, *when available*.
- **Decision gate:** Expand only if post-pilot evidence supports improvement and costs are acceptable. **No improvement percentage or return on investment is forecast from this dataset.**

---

## 6. KPI dashboard / reporting spec for a future company workflow

If management wanted recurring reporting, I would propose:

1. **Executive view:** Eligible orders, on-time %, late %, late count; comparison period with sample sizes.
2. **Geographic view:** Late count + late rate by destination state and city; minimum-volume threshold, not rate alone.
3. **Operational drill-down:** Seller × destination corridor with handoff and carrier event data (not available in current public dataset).
4. **Customer-experience view:** Reviewed-order coverage, mean score, % poor rating by delivery status.
5. **Quality guardrails:** Missing delivery timestamps, canceled-with-delivery cases, duplicate order IDs, orphan keys, source-to-target reconciliation and JOIN-fan-out checks.

**Data pipeline requirement:** Reuse validated order-grain views or separate child-table aggregates. Do not join raw order items × payments × reviews and then sum monetary fields without controlling grain.

---

## 7. Quality assurance and limitations

### Checks that actually passed in the project

- 9 tables imported; their row counts reconciled to the dataset source counts reported during import.
- Core order audit findings matched between Excel/Power Query and SQL: **8** delivered orders lacking actual delivery date; **6** canceled orders with delivery timestamp.
- Duplicate `order_id` count: **0**; orphan order items, payments and reviews: **0** in tested checks.
- Overall delivery KPIs independently reconciled: **96,478 delivered**, **8 missing actual timestamps**, **96,470 eligible**, **6,534 late**.
- JOIN fan-out measured and compared against separately aggregated financial totals.
- Review coverage and grouped rating/poor-rating KPIs independently reproduced.
- Freight segment totals reconciled to overall eligible and late-order totals.

### Constraints that remain

- Public historical data is **not a live/current 2026 company performance report**.
- Detailed text-escaping / all review-comment payload integrity was not fully independently audited, even though review counts and score validation passed.
- The corrected monthly trend output is not available for verified month-over-month management conclusions.
- No direct carrier-level, warehouse, route, contact-center or cancellation-cause logs were provided; **root causes remain unproven**.
- One seller may operate across varied destinations, and seller analysis covered **single-seller orders only**.
- Reviews are not present for every eligible order; missing-review rates differ between late and on-time groups.
- Some city/seller comparisons are based on modest sample sizes and can be unstable.
- Price, freight, item value and payment totals do not establish recognized revenue, operational cost, profit or margin.
- This is descriptive SQL analytics and AI-assisted communication; **no predictive AI model or causal experiment was built**.

---

## 8. Human + AI workflow — what I actually did

**My work:** Imported and reconciled the CSV files in MySQL, designed and executed SQL analyses, reviewed JOIN logic and KPI definitions, corrected a DATETIME-vs-DATE mistake, checked source/target data quality, and validated key results.

**AI assistance:** Helped draft a freight segmentation query, explain SQL logic, structure findings, identify assumptions, and prepare an executive-style write-up. Every factual number included here comes from the SQL results I shared during the project; AI did not access my local MySQL server or invent operational records.

**What I would tell a manager:** *“I can show where late delivery is concentrated, how it is associated with lower reviews, and which operational checks should happen next. I cannot confirm why those delays happened without shipment-stage data. I recommend a targeted pilot and KPI tracking instead of assuming a cause.”*

---

## 9. Final recommendation — one-paragraph decision memo

My analysis identifies **delivery reliability in RJ and specific destination/seller segments** as worthwhile operational investigation priorities. The association between late delivery and poor review scores is particularly large, which makes delivery performance relevant to customer experience. I would ask logistics and marketplace operations for carrier scans, pickup/handoff times, route details and promise-date policies, then run a targeted intervention and measure changes against a credible baseline or control. I would **not** claim delivery fees or sellers caused the problem, and would avoid blanket financial incentives until there is evidence they solve the actual issue.

**Step 08 deliverable:** Complete, evidence-based first draft of business insights and recommendations.  
**Next:** **Step 09 — Final Business Case Study**: turn this analysis into a concise, portfolio-ready narrative with method, visuals, results, recommendations, limitations and interview-ready explanation.
