# Step 03 — Raw CSV Audit & Pre-Import Data Validation

**Project:** Stage 7 — Olist Marketplace Delivery Reliability & Customer Experience Intelligence  
**Source:** Olist Brazilian E-Commerce Public Dataset (Kaggle)  
**Audit date:** 25 November 2026  
**Status:** **COMPLETED — scoped pre-import audit**  
**Next step:** Step 04 — MySQL Database Creation  
**Evidence:** Checks performed by the project learner in Excel / Power Query; results reviewed using submitted formulas, screenshots, pivot output and exception rows. **The original CSV files have not been independently loaded or re-executed in MySQL.**

> **Scope boundary:** Step 03 covers source presence, all nine CSV headers, and deeper pre-import checks on the two core tables (`orders` and `order_items`). It **does not** mean all nine CSVs are fully quality-certified. Data-type, full-table NULL, foreign-key, and reconciliation tests for the remaining tables are scheduled after MySQL import in Steps 05 and 07.

## 1. Objective & audit rules

Before creating the SQL database, confirm that the raw dataset is available, understand the table grain and keys, inspect critical order-status/timestamp inconsistencies, and test the `orders` ↔ `order_items` relationship.

**Rules applied:**
- Preserve original CSVs; do not delete, overwrite, deduplicate or impute raw records.
- Treat empty timestamps according to business context: not every blank is a defect.
- Use **exact matching** for ID joins; fuzzy matching is inappropriate for hash-like `order_id` values.
- Record *observed findings* separately from *possible explanations*. Do not invent cancellation or delivery reasons.
- Distinguish **order-level** rows from **order-item-level** rows to avoid JOIN fan-out and incorrect KPIs.

## 2. Step 03A — Dataset acquisition & schema inventory

**Acquisition:** Downloaded and extracted the dataset ZIP from https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce. Screenshots show all nine files stored locally under:

`D:\study time\SQL\Olist_SQL_Project\Stage7_Olist_SQL_Project\Olist_Raw_Data\archive\`

Windows displays `.csv` files with an Excel-associated icon/type; the source files were treated as CSVs, not as native `.xlsx` workbooks.

| # | CSV file | Column names observed | Header verified |
|---|---|---|---|
| 1 | `olist_customers_dataset.csv` | `customer_id`, `customer_unique_id`, `customer_zip_code_prefix`, `customer_city`, `customer_state` | Yes |
| 2 | `olist_geolocation_dataset.csv` | `geolocation_zip_code_prefix`, `geolocation_lat`, `geolocation_lng`, `geolocation_city`, `geolocation_state` | Yes |
| 3 | `olist_order_items_dataset.csv` | `order_id`, `order_item_id`, `product_id`, `seller_id`, `shipping_limit_date`, `price`, `freight_value` | Yes |
| 4 | `olist_order_payments_dataset.csv` | `order_id`, `payment_sequential`, `payment_type`, `payment_installments`, `payment_value` | Yes |
| 5 | `olist_order_reviews_dataset.csv` | `review_id`, `order_id`, `review_score`, `review_comment_title`, `review_comment_message`, `review_creation_date`, `review_answer_timestamp` | Yes |
| 6 | `olist_orders_dataset.csv` | `order_id`, `customer_id`, `order_status`, `order_purchase_timestamp`, `order_approved_at`, `order_delivered_carrier_date`, `order_delivered_customer_date`, `order_estimated_delivery_date` | Yes |
| 7 | `olist_products_dataset.csv` | `product_id`, `product_category_name`, `product_name_lenght`, `product_description_lenght`, `product_photos_qty`, `product_weight_g`, `product_length_cm`, `product_height_cm`, `product_width_cm` | Yes |
| 8 | `olist_sellers_dataset.csv` | `seller_id`, `seller_zip_code_prefix`, `seller_city`, `seller_state` | Yes |
| 9 | `product_category_name_translation.csv` | `product_category_name`, `product_category_name_english` | Yes |

**Schema notes:** `product_name_lenght` and `product_description_lenght` are spelled that way in the raw dataset; do not silently rename the original source headers. The `geolocation` file may be too large for safe full review in an Excel worksheet; full-row verification is deferred to database import.

## 3. Step 03B — Orders: volume, status and required IDs

**Source:** `olist_orders_dataset.csv`  
**Observed Excel rows:** 99,442 including one header  
**Data records:** **99,441**

| `order_status` | Count of `order_id` |
|---|---:|
| approved | 2 |
| canceled | 625 |
| created | 5 |
| delivered | 96,478 |
| invoiced | 314 |
| processing | 301 |
| shipped | 1,107 |
| unavailable | 609 |
| **Total** | **99,441** |

**Reconciliation:** The eight Pivot Table status counts sum to 99,441, matching the recorded data-row count.  
**Required ID completeness:** No blank `order_id` or `customer_id` values were reported in the learner's Excel check.

### Finding 01 — Delivered status but actual delivery timestamp missing

**Formula (columns A:H; header in row 1):**

```excel
=COUNTIFS(C2:C99442,"delivered",G2:G99442,"")
```

**Observed result:** **8** rows where `order_status = delivered` but `order_delivered_customer_date` is blank.

| Evidence | Observed count |
|---|---:|
| Delivered rows | 96,478 |
| Delivered rows with missing customer-delivery timestamp | 8 |
| Among these 8, carrier timestamp available | 7 |
| Among these 8, carrier timestamp also missing | 1 |
| Among these 8, order approval timestamp available | 8 |
| Among these 8, estimated delivery timestamp available | 8 |

**Order IDs of the eight affected records:**

```text
2d1e2d5bf4dc7227b3bfebb81328c15f
f5dd62b788049ad9fc0526e3ad11a097
2ebdfc4f15f23b91474edf87475f108e
e69f75a717d64fc5ecdfae42b2e8e086
0d3268bad9b086af767785e3f0fc0133
2d858f451373b04fb5c984a1cc2defaf
ab7c89dc1bf4a1ead9d6ec1ec8968a84
20edc82cf5400ce95e1afacc25798b31
```

The exceptional record `2d858f451373b04fb5c984a1cc2defaf` lacks **both** carrier and customer-delivery timestamps.

**Interpretation:** A delivery-completion timestamp inconsistency is present; whether it comes from a tracking, processing or source-record issue is **unknown**.  
**Decision:** Preserve all eight. Flag `delivered_missing_actual_delivery_date`. Exclude these rows **only from metrics requiring an observed actual delivery timestamp** (for example, delivery duration and on-time delivery performance), while retaining them for appropriately defined order-status counts.

## 4. Step 03C — Orders: `order_id` uniqueness

**Formula:**

```excel
=COUNTA(A2:A99442)-ROWS(UNIQUE(A2:A99442))
```

**Observed duplicate `order_id` count:** **0**.  
**Interpretation:** All 99,441 observed `orders` records have distinct nonblank `order_id` values. `order_id` is a suitable **candidate primary key**, subject to rechecking after MySQL import.

## 5. Step 03D — Canceled status with recorded actual delivery

**Formula:**

```excel
=COUNTIFS(C2:C99442,"canceled",G2:G99442,"<>")
```

**Observed result:** **6 of 625 canceled orders** (~0.96%) have a nonblank `order_delivered_customer_date`.

| `order_id` | Purchase date | Carrier date | Actual delivery date | Estimated date | Observation |
|---|---|---|---|---|---|
| `1950d777989f6a877539f53795b4c3c3` | 2018-02-19 | 2018-02-20 | 2018-03-21 | 2018-03-09 | Actual delivery date is 12 calendar dates after estimate |
| `dabf2b0e35b423f94618bf965fcb7514` | 2016-10-09 | 2016-10-13 | 2016-10-16 | 2016-11-30 | Actual delivery date precedes estimate |
| `770d331c84e5b214bd9dc70a10b829d0` | 2016-10-07 | 2016-10-11 | 2016-10-14 | 2016-11-29 | Actual delivery date precedes estimate |
| `8beb59392e21af5eb9547ae1a9938d06` | 2016-10-08 | 2016-10-14 | 2016-10-19 | 2016-11-30 | Actual delivery date precedes estimate |
| `65d1e226dfaeb8cdc42f665422522d14` | 2016-10-03 | 2016-10-25 | 2016-11-08 | 2016-11-25 | Actual delivery date precedes estimate |
| `2c45c33d2f9cb8ff8b1c86cc28c11c30` | 2016-10-09 | 2016-10-14 | 2016-11-09 | 2016-12-08 | Actual delivery date precedes estimate |

**Timestamp order:** All six supplied records have purchase → approval → carrier → actual delivery in chronological order. The conflict is **status versus existence of a customer-delivery timestamp**, not an obvious reversal of these event timestamps.

**Critical limitation:** No cancellation timestamp or reason was supplied. We cannot conclude that customers canceled *after* delivery, that the delivery occurred successfully, or that refunds or software bugs caused the inconsistency.

**Decision:** Preserve and flag all six as `canceled_with_delivery_timestamp`. For primary delivery KPIs, use an explicit business rule (for example, delivered status **and** an actual delivery timestamp), and document sensitivity analyses if alternate definitions are tested.

## 6. Step 03E — Order items: row grain & composite-key uniqueness

**Source:** `olist_order_items_dataset.csv`  
**Observed worksheet rows:** 112,651 including one header  
**Data records:** **112,650**

**Meaning of columns:**
- `order_id`: links an item record to its parent order (not unique within the items table).
- `order_item_id`: item sequence number **within the order** (not globally unique).
- `product_id`: product reference.
- `seller_id`: seller reference.
- `shipping_limit_date`: shipping-related deadline.
- `price`: product/item listed transaction value recorded on that item row.
- `freight_value`: freight/shipping amount recorded on that item row.

**Grain:** One row represents one **order-item record**, not one full order. A single order can legitimately have multiple item rows, including repeated product IDs.

**Candidate composite key:** (`order_id`, `order_item_id`).

```excel
=COUNTA(A2:A112651)-ROWS(UNIQUE(A2:A112651&"|"&B2:B112651))
```

**Observed repeated composite-key combinations:** **0**.  
**Interpretation:** No repeated (`order_id`, `order_item_id`) pairs were found in the checked range. Repeated `order_id` values by themselves are normal, not duplicates.

## 7. Step 03F — Order items: distinct parent orders

```excel
=ROWS(UNIQUE(A2:A112651))
```

**Observed distinct `order_id` in items:** **98,666**.

| Measure | Count |
|---|---:|
| All orders in `orders` | 99,441 |
| Distinct orders represented in `order_items` | 98,666 |
| Total item rows | 112,650 |
| Difference between order counts | **775** |

**Caution:** Difference in distinct key counts is not by itself proof of exactly 775 missing order relationships; that requires set comparison. The exact-match Left Anti Join below supplied that comparison.

## 8. Step 03G — Orders absent from order items (forward relationship)

**Method:** Power Query **Merge Queries as New**, first table `olist_orders_dataset`, second `olist_order_items_dataset`, key `order_id`, join **Left Anti**, **fuzzy matching OFF**. The exact join uses `Table.NestedJoin`, not `Table.FuzzyNestedJoin`.

**Observed unmatched order rows:** **775**, with this status profile:

| `order_status` | Orders with no item record |
|---|---:|
| canceled | 164 |
| created | 5 |
| invoiced | 2 |
| shipped | 1 |
| unavailable | 603 |
| **Total** | **775** |

**Reconciliation:** 164 + 5 + 2 + 1 + 603 = 775. There were **no delivered orders** in the unmatched set.

**Interpretation:** The unmatched orders are predominantly `unavailable`, followed by `canceled`; absence of item rows does **not** automatically mean corrupt source data or establish why the order had that status.

**Decision:** Keep unmatched orders. An `INNER JOIN` to items would remove them; use a `LEFT JOIN` or carefully scoped analysis when all orders, non-delivery statuses, or cancellation/unavailable rates must remain represented.

## 9. Step 03H — Order items absent from orders (reverse relationship)

**Method:** Power Query exact Left Anti Join, first table `olist_order_items_dataset`, second `olist_orders_dataset`, key `order_id`, fuzzy matching OFF. Screenshot formula showed:

```powerquery
Table.NestedJoin(olist_order_items_dataset, {"order_id"}, olist_orders_dataset, {"order_id"}, "olist_orders_dataset", JoinKind.LeftAnti)
```

**Observed screenshot:** Empty results preview, **consistent with zero unmatched item records**.  
**Evidence limit:** A numeric **Transform → Count Rows** output was not separately provided. Record this as **0 rows shown in preview / numerical verification pending after import**, not an independently measured definitive zero.

**Interpretation:** Preliminary evidence suggests no orphan `order_items.order_id`; confirm with MySQL anti-join in Step 05 or Step 07.

## 10. Consolidated pre-import audit decisions

| Audit area | Observation | Action |
|---|---|---|
| CSV file inventory and headers | 9 files and header lists observed | Preserve originals; use source header names |
| Orders status distribution | 99,441 rows across 8 statuses | Use as baseline for post-import reconciliation |
| Orders required IDs | 0 missing IDs reported | Recheck after import |
| Orders candidate PK | 0 duplicate `order_id` reported | Use as primary key candidate |
| Delivered orders missing delivery timestamp | 8 | Flag; exclude from metrics requiring actual delivery time |
| Canceled orders with delivery timestamp | 6 | Flag; do not assume reason or true completed status |
| Order-item composite key | 0 duplicate (`order_id`, `order_item_id`) reported | Preserve all valid item lines |
| Orders with no item match | 775 (status breakdown verified) | Preserve and avoid unintentional INNER JOIN exclusion |
| Item rows with no order match | Preview appears empty | Verify numeric orphan count in MySQL |
| Remaining 7 tables | Presence and headers verified; full quality audit not yet run | Validate counts, nulls, keys and relationships after import |

## 11. Deferred checks (not part of completed Step 03 scope)

These tests belong to the subsequent technical workflow and are **not claimed as already done**:

**Step 04 — Database creation**
- Choose MySQL-compatible types, correct key grain, source-field spelling, and explicit nullability.
- Decide loading strategy for foreign-key relationships without silently dropping rows.

**Step 05 — Import and database reconciliation**
- Import and confirm all **9** CSVs without accidental truncation.
- Match SQL row counts to original CSV row counts for every table.
- Validate key nulls, duplicate candidate keys and orphan references in SQL.
- Confirm reverse `order_items` → `orders` unmatched count numerically.
- Review timestamp parsing and NULL representation.

**Step 06–07 — Analysis and result validation**
- Define order-level versus item-level KPI grain before joins.
- Prevent double counting across items, payments and reviews.
- Validate delivery, delay, customer-review and freight metrics under documented business rules.
- Distinguish association from causation; do not invent business findings.

## 12. Step 03 completion statement

**Step 03 is closed for its agreed pre-import scope.** We have verified all nine file/header names and completed deeper Excel/Power Query checks on `orders` and `order_items`. The audit documented real exceptions and join behavior. Full-dataset SQL validation remains intentionally scheduled for Steps 05 and 07, so the pre-import completion status must **not** be described as universal data-quality certification.

**Next execution:** **Step 04 — MySQL Database Creation**. Create schema/tables one at a time, understand every datatype and key, and only then load data.
