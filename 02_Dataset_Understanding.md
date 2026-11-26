# Step 02 — Olist Dataset Understanding / Relational Data Dictionary

**Status:** Reference guide completed from published schema. Actual local CSV counts and row audit are NOT yet verified by us—those start in Step 03.

## 1. Yeh dataset exactly kya hai?

Source: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

Olist ka public historical, anonymized Brazilian e-commerce dataset: approximately 100,000 orders across **2016–2018**. It contains **9 relational CSV files**. Isko real historical business data bol sakte hain, live Olist operations nahi.

**Currency:** Brazilian Real (`BRL`), not INR. **License on Kaggle :**CC BY-NC-SA 4.0; raw CSVs ko GitHub mein blindly redistribute nahi karna—project README mein original link/citation denge.

## 2. SQL mein `grain` kya hota hai?

**Grain = ek row kis business cheez ko represent karti hai.**
- Orders: 1 row = 1 order.
- Order items: 1 row = ek order ke andar ek item line.
- Payments: 1 row = one payment record/sequence, ek order ke multiple payments ho sakte hain.
- Reviews: 1 row = review record, har order par exactly ek review guaranteed nahi.
- Customers: `customer_id` order-specific ID hai; same real buyer ke multiple orders ko `customer_unique_id` se relate kar sakte hain.

**Example (only conceptual, NOT dataset finding):** 1 order mein 2 items aur 2 payment rows hon -> direct JOIN on `order_id` gives 2 x 2 = 4 rows. `SUM(price)` twice count ho sakta hai. Isliye item/freight/payment totals pehle **per order separately aggregate**, baad mein JOIN.

## 3. Nine CSV files and what they mean

| CSV file | Grain / unique identifier | Core fields / use |
|---|---|---|
| `olist_orders_dataset.csv` | 1 row / order; `order_id` | `customer_id`, `order_status`, purchase, approval, carrier, actual & estimated delivery timestamps |
| `olist_customers_dataset.csv` | 1 row / `customer_id` (usually order-specific) | `customer_unique_id`, ZIP prefix, city, state; repeated buyers |
| `olist_order_items_dataset.csv` | 1 item row / (`order_id`, `order_item_id`) | `product_id`, `seller_id`, `price`, `freight_value`, `shipping_limit_date` |
| `olist_order_payments_dataset.csv` | 1 payment sequence / (`order_id`, `payment_sequential`) | `payment_type`, `payment_installments`, `payment_value` |
| `olist_order_reviews_dataset.csv` | 1 review row; `review_id` alone may repeat | `order_id`, `review_score`, comments, review dates |
| `olist_products_dataset.csv` | 1 row / `product_id` | product category, dimensions, weight, photos; some fields missing |
| `olist_sellers_dataset.csv` | 1 row / `seller_id` | seller ZIP prefix, city, state |
| `olist_geolocation_dataset.csv` | Multiple locations can share ZIP prefix | `geolocation_zip_code_prefix`, latitude/longitude/city/state; optional advanced geo analysis |
| `product_category_name_translation.csv` | 1 row / `product_category_name` | Portuguese-to-English category translation |

**Important:** 9 files available; all 9 are sources, not all need to be joined in every business query. Initial analysis mainly uses orders, customers, items, reviews; payments, products, sellers and category translation add context when required. Geolocation is optional and large (over 1M rows in published profiles).

## 4. Main order table — fields to understand

`olist_orders_dataset.csv`:

- `order_id`: order ki identity.
- `customer_id`: orders-to-customers JOIN key.
- `order_status`: examples `delivered`, `canceled`, `shipped`, `processing`, etc. Exact distinct values audit/SQL se verify honge.
- `order_purchase_timestamp`: customer ne order kab place kiya.
- `order_approved_at`: approval timestamp; missing value ka matlab automatically error nahi.
- `order_delivered_carrier_date`: carrier ko handover event timestamp.
- `order_delivered_customer_date`: customer ke paas actual delivery time.
- `order_estimated_delivery_date`: promised/estimated delivery DATE; compare by calendar date thoughtfully.

## 5. Relationship map (samjho, abhi SQL nahi)

```text
customers (customer_id)
    |  one customer record per order
    v
orders (order_id) -------------------> order_payments (order_id, payment_sequential)
    |  one-to-many                      [multiple payment rows possible]
    |
    +-------------------------------> order_reviews (order_id)
    |                                  [0, 1, or multiple review rows]
    |
    v
order_items (order_id, order_item_id)
    |         |
    v         v
products    sellers
    |
    v
category translation
```

Note: `customers.customer_unique_id` connects repeat purchases by the same anonymized buyer. `geolocation` links through ZIP prefix only after carefully aggregating/mapping ZIP values; a raw ZIP join can multiply rows.

## 6. Most important data traps

1. **Different grains:** orders, items, payments, reviews—counting rows after naive JOIN gives wrong totals.
2. **Repeated `review_id`:** don't assume globally unique. Profile actual uniqueness; reviews may be multiple per order. Dedupe policy needs business justification.
3. **Delivery metrics:** cancelled/unavailable/not-delivered orders must not be silently treated as "late delivered". Track missing delivery separately.
4. **Estimated delivery date vs timestamp:** DATE comparison avoids same-day midnight artifact if promise is date-based.
5. **`seller_id` on item:** same order can have different sellers, but delivery timestamp is order-level. Can't causally attribute late arrival to one seller.
6. **`freight_value` is money charged/recorded for shipping:** neither delivery charge causal effect nor net fulfillment cost is established.
7. **Review selection bias:** only customers with review data appear in rating analysis.
8. **Historical snapshot:** dataset is 2016–18; no claim about 2026 Olist KPIs.
9. **Source preservation:** raw CSV untouched; transformations/reconciliation documented.

## 7. Key SQL concepts we will actually demonstrate

- Keys and constraints, relationship/cardinality diagrams.
- Data profiling: `COUNT`, `COUNT(DISTINCT ...)`, `IS NULL`, grouped status breakdown.
- JOIN, LEFT JOIN, cautious bridge/aggregation.
- `CASE WHEN`, `DATEDIFF`, `DATE`, month grouping, CTEs.
- Windows such as `ROW_NUMBER`, `LAG`, seller/city rankings, use only when suitable.
- Views and EXPLAIN; indexes based on actual query shapes and measurement.
- Independent reconciliation: raw row counts vs imported rows; detail vs aggregate sums; tested denominator.

## 8. Specific limits to record in our final write-up

This dataset lacks rich live delivery-routing events, courier capacity, actual cost-to-serve, complete refund/profit records and experimental assignment. Isse customer review and late delivery ka **association** analyze kar sakte hain, unequivocal **causal proof** nahi.

## 9. Sources and verification boundary

- Source dataset + license: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
- Olist-origin explanatory README mirrored here: https://github.com/spdrio/Brazilian-E-Commerce-Public-Dataset-by-Olist/blob/master/README.md
- Independent profiling reference (for field listing, **not** our verified counts): https://github.com/NFP-05/End-to-End-Olist-E-Commerce-Platform/blob/main/docs/data_dictionary.md

**We have not opened/downloaded your actual CSV files yet.** Step 03 will verify filenames, headers, sample rows and file characteristics from your exact download; until then published row counts are external references only.

**Next:** Step 03 — practical raw-file inspection. No homework or test for Steps 00–02.
