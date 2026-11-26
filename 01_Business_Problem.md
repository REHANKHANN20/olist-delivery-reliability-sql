# Step 01 — Business Problem / Business Requirements

**Status:** Foundation completed. Yeh planning document hai, findings report nahi.

## 1. Company aur stakeholder context

**Company context:** Olist ek Brazilian marketplace platform ke through different sellers ko customers se connect karta hai. Public anonymized 2016–2018 dataset mein orders, order items, delivery dates, customer location, payments, reviews aur sellers ke records milte hain.

**Project stakeholder (hypothetical case study):** Marketplace Operations Manager / Head of Customer Experience. Yeh fictional stakeholder role hai—hum Olist ke behalf par officially kaam nahi kar rahe.

**Manager ka decision:** Limited effort/resources se kis geography, service segment, shipping promise ya seller group mein delivery reliability improve karne ka first pilot start karein?

## 2. One main question

> **Where is delivery reliability weaker, how does it relate to the customer's review score, and which observable operational patterns should management investigate first?**

Simple Hinglish: "Orders kahan late pahunch rahe hain, customer experience ke saath kya connection hai, aur operations team sabse pehle kya investigate kare?"

## 3. Core business questions (no numbers invented)

| # | Business question | SQL evidence we'll seek | Decision use |
|---|---|---|---|
| BQ1 | Kitne eligible delivered orders promised date tak deliver hue? | On-time % by purchase period | Monitor overall reliability |
| BQ2 | Kin states/cities ya months mein late deliveries relatively high hain? | Late %, delivered order count, credible sample size | Prioritize investigation |
| BQ3 | Delivery days & missed promised dates ka review score se kya association hai? | Avg review score / share low reviews by timing category | Understand customer experience |
| BQ4 | Freight values ke across delays ka pattern kya hai? | Comparable bands/segments; confounders note | Avoid simplistic pricing claims |
| BQ5 | Multi-seller orders aur shipping limit dates mein kya unusual patterns hain? | Seller/item-level flags; order-level constraints | Operational follow-up questions |

**We are not investigating "root cause proven" without driver/warehouse/dispatch logs.** Is dataset mein detailed operational causes fully capture nahi hote. "Potential contributing pattern" aur "verified cause" clearly alag likhenge.

## 4. Initial KPI definitions (final exact SQL after data audit)

### KPI A — Eligible delivered orders
`orders` mein status = `delivered`, actual delivery timestamp present, estimated delivery date present, dates logically valid. Is denominator ko clearly label karna.

### KPI B — On-time delivery rate
`eligible delivered orders with DATE(actual_delivery) <= DATE(estimated_delivery)` / `all eligible delivered orders` * 100.

**Why DATE():** Estimated field ka time often `00:00:00` hota hai. Same-day 3 PM delivery ko falsely late count nahi karna chahiye if promise a calendar day hai. We will audit this assumption and explain it.

### KPI C — Late delivery rate
`eligible delivered orders with DATE(actual_delivery) > DATE(estimated_delivery)` / `all eligible delivered orders` * 100.

### KPI D — Actual delivery duration
Time between `order_purchase_timestamp` and `order_delivered_customer_date` in days for valid delivered orders. Negative durations/NULL investigate. "Purchase-to-delivery" ≠ carrier transit alone.

### KPI E — Review score relationship
Average review score (1–5) / % low ratings (e.g. scores 1–2) among reviews with valid linked delivered orders, compared by on-time vs late status. **Must count reviews and unique orders separately**: review table may contain multiple review rows for an order.

### KPI F — Freight value
Item-level `freight_value` aggregate **per order first**; use BRL currency. **Freight charged is not validated fulfillment cost or profit.** Incomplete returns/refunds/taxes not modeled.

## 5. Scope / out-of-scope

### In scope
- SQL relational modeling, import, data-quality checks.
- Order-level delivery metrics & geographic / monthly breakdown.
- Carefully modeled order-item freight and review associations.
- Transparent business recommendations with limitations.

### Out of scope (unless separately sourced)
- Live 2026 company KPIs; exact 2026 market behavior.
- Rider shortage/dispatch root causes, delivery-route tracing, detailed cost-to-serve.
- Proven causes of low reviews, causal impact of freight policy.
- Confirmed profit margin, lifetime value, A/B test results.
- Full production ETL or automated daily jobs (possible later).

## 6. Why SQL matters for real companies

A marketplace ke data alag relational tables mein stored hote hain. Operations manager ko ek order-level KPI chahiye. Analyst ko JOINs, CTEs, CASE, GROUP BY, windows, validation aur data contracts use karke reliable answers nikalne hote hain. Agar order-items x payments direct join ho gaya, values inflate ho sakti hain. Isliye **grain before JOIN** is project's main technical principle.

## 7. Acceptance criteria

- Every KPI ka source, filter, denominator aur observation period documented.
- Source-to-database row reconciliation done.
- At least 3 meaningful segments with sufficient sample-count visibility.
- JOIN fan-out tests pass; missing timestamp/review bias explained.
- Recommendations evidence se linked; no invented financial ROI.
- Interview mein analyst assumptions/limitations defend kar sake.

## 8. Decision statement for the eventual case study

**We will recommend action only after verifying which segment differs, how big the gap is, and which alternative explanations remain.** If data cannot identify true operational cause, explicitly request dispatch, courier, seller prep, SLA and customer support event data instead of pretending to know.

**Next:** Read Step 02 data guide. Steps 00–02 are documentation; koi separate assignment nahi.
