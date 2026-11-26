# Step 05 — Data Import Notes

**Project:** Olist Marketplace Delivery & Customer Experience Intelligence  
**Database:** `olist_sql_project`  
**Tools:** MySQL Workbench, MySQL 8.x, Excel  
**Data source:** Olist Brazilian E-Commerce Public Dataset (Kaggle)  
**Status:** **Completed — all 9 tables populated and core SQL quality checks reviewed**  
**Updated:** 26 November 2026

> **Why I wrote these notes:** Is step mein maine sirf CSV import nahi kiya. Ek slow method try kiya, real import issue face kiya, usko investigate kiya, fast bulk import seekha, aur finally SQL se verify kiya ki data database mein properly available hai. Yeh meri actual project execution ka record hai — sirf theoretical instructions nahi.

---

## 1. Step 05 ka main objective

Step 04 mein maine `olist_sql_project` database aur **9 empty relational tables** create ki thi. Ab goal tha real Olist CSV files ko MySQL mein load karna, taaki next steps mein JOINs, KPIs aur business analysis directly real data par perform kar sakun.

**Mera workflow:**

`Downloaded CSV files → Existing MySQL tables → Bulk import → Record counts → SQL data-quality checks → Business analysis`

Raw CSV files ko edit nahi kiya. Unko original form mein local project ke `Olist_Raw_Data/archive/` folder mein rakha.

### My local dataset location

```text
D:/study time/SQL/Olist_SQL_Project/Stage7_Olist_SQL_Project/Olist_Raw_Data/archive/
```

Yeh local project path hai; kisi aur system par import repeat karne ke liye path update karna padega.

---

## 2. Starting point — Database ready, but tables empty

Import start karne se pehle maine confirm kiya:

- `olist_sql_project` database available tha.
- `SHOW TABLES` se **9 tables** available thi.
- Har table ka individual `COUNT(*)` **0** tha.
- Tables ke primary keys, foreign keys aur column data types Step 04 mein define ho chuke the.

**Important learning:** Multiple tables ko comma-separated `FROM customers, orders, ...` se count karna sahi method nahi hai; woh **CROSS JOIN / Cartesian product** create karta hai. Har table ka count independently ya `UNION ALL` se nikalna chahiye.

---

## 3. Pehla method — Workbench Table Data Import Wizard

Sabse pehle maine `customers` table par **Right-click → Table Data Import Wizard** use kiya:

1. `olist_customers_dataset.csv` choose ki.
2. **Use existing table** mein `olist_sql_project.customers` select ki.
3. Column mapping inspect ki aur import start kiya.

**Problem:** Import bahut slow chal raha tha. Bahut kam records import hue the aur process practical nahi lag raha tha, especially jab baaki files aur ek 1-million-row geolocation file import karni thi.

**Maine kya kiya:** Wizard import stop kiya, partially imported customers data clear kiya aur table ko recreate karke empty state confirm ki. Uske baad main bulk-import method par shift hua.

**Learning:** GUI Import Wizard chhote datasets ke liye convenient hai, lekin bade CSV files ke liye faster scripted loading better approach ho sakti hai.

---

## 4. Fast import setup — `LOAD DATA LOCAL INFILE`

Maine MySQL ka bulk-loading command `LOAD DATA LOCAL INFILE` use kiya. Ismein file ka local path query mein specify karte hain aur MySQL CSV records ko bulk mein load karta hai.

### Settings jo maine configure ki

**Server-side check:**

```sql
SHOW GLOBAL VARIABLES LIKE 'local_infile';
```

Maine local trusted server par `local_infile` ko **ON** kiya aur verify kiya.

**Workbench client-side setting:**

`MySQL Connections → mysql local → Edit Connection → Advanced → Others`

Wahan yeh option add kiya:

```text
OPT_LOCAL_INFILE=1
```

Connection ko reconnect karke `local_infile = ON` confirm kiya. Iske baad MySQL Workbench se bulk-import queries run ki.

**Security note:** `LOCAL INFILE` permission ko sirf trusted local files aur server ke liye enable kiya. Project ke baad zaroorat na ho toh is capability ko disable karna sensible hai.

---

## 5. Main CSV import query ka structure

Har file ki query alag thi, kyunki tables ke columns alag hain. Lekin structure mostly same tha:

```sql
LOAD DATA LOCAL INFILE 'PATH_TO_FILE.csv'
INTO TABLE target_table
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(column_1, column_2, @raw_column_3)
SET column_3 = NULLIF(TRIM(TRAILING '\r' FROM @raw_column_3), '');
```

*Yeh format samjhane ke liye template hai, directly executable complete table-specific query nahi.*

| SQL part | Simple meaning |
|---|---|
| `LOAD DATA LOCAL INFILE` | Mere computer ki CSV file ko MySQL table mein bulk load karna |
| `INTO TABLE` | Kaunsi existing table mein data jayega |
| `FIELDS TERMINATED BY ','` | CSV fields comma se separated hain |
| `OPTIONALLY ENCLOSED BY '"'` | Text fields quoted bhi ho sakte hain |
| `ESCAPED BY ''` | Mere later import attempts mein use ki gayi escape setting |
| `LINES TERMINATED BY '\n'` | New line se next CSV record read karna |
| `IGNORE 1 LINES` | Column-header row skip karna; normally first data row nahi |
| `@variable` + `NULLIF(...)` | Empty values ko SQL `NULL` mein convert karna |
| `TRIM(TRAILING '\r' ...)` | Windows-style line endings ka extra carriage return remove karna |

**Key learning:** Raw data ko table mein daalne se pehle format, data type, NULLs, dates aur CSV quoting ko samajhna zaroori hai. `IGNORE 1 LINES` ko remove karna first-row problem ka correct fix nahi hota, kyunki header skip karna needed hai.

---

## 6. Real issue #1 — Customers ka first record missing

First bulk-import attempt ke baad maine results check kiye:

| Check | Result |
|---|---:|
| CSV data records (Excel, header excluded) | 99,441 |
| First SQL import | 99,440 |
| SQL distinct `customer_id` count | 99,440 |
| Missing records | **1** |
| Minimum / maximum imported ID length | 32 / 32 characters |

Maine Excel se **first aur last customer IDs** compare kiye. First CSV customer ID SQL table mein nahi mili (`COUNT(*) = 0`), lekin last customer ID present thi (`COUNT(*) = 1`).

**Missing first customer ID:**

```text
06b8999e2fba1a1fbc88172c00ba8bc7
```

Maine first CSV row ke actual values verify karke us record ko manually `INSERT INTO customers` se restore kiya.

**Final verification:**

```sql
SELECT COUNT(*) AS total_customers,
       COUNT(DISTINCT customer_id) AS unique_customers
FROM customers;
```

**Actual result:** **99,441 total customers; 99,441 unique customer IDs.**

**Learning:** Import successfully run ho jana kaafi nahi. Source vs target record count aur actual identifiers ko reconcile karna zaroori hai.

---

## 7. Real issue #2 — Sellers mein bhi same pattern

Sellers CSV ke saath bhi similar mismatch mila:

| Check | Result |
|---|---:|
| CSV data records | 3,095 |
| First SQL import | 3,094 |
| Difference | **1** |
| Corrected final SQL count | **3,095** |

Maine check kiya ki **first seller record missing** tha. Source value verify karne ke baad usko bhi `INSERT INTO` se restore kiya.

Is point par mujhe samajh aaya ki har import ke baad manually missing first row insert karna efficient solution nahi hai. Isliye CSV parsing settings dobara inspect ki.

---

## 8. CSV escaping correction — Kya change kiya?

Earlier import statements mein ek setting aisi thi:

```sql
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
```

Later imports ke liye maine yeh form use kiya:

```sql
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY ''
```

Is change ke baad remaining tables ke **reported final row counts** expected Olist record counts se match hue.

**Careful conclusion:** Meri execution mein escaping setting change karne ke baad issue repeat nahi hua, **lekin maine controlled test se prove nahi kiya ki sirf wahi first-row loss ka exact cause tha**. Isliye documentation mein confirmed root cause claim nahi kar raha.

**Remaining technical caution:** `order_reviews` mein free-text comments hain. Quotes, commas aur multiline text ke liye `ESCAPED BY ''` ka behavior carefully validate karna chahiye. Matching row counts alone complete text integrity ka proof nahi hain.

**Reproducibility note:** Mere original `05_Bulk_Import_Olist.sql` starter script mein earlier escaping configuration ho sakti hai. GitHub par final publish karne se pehle file ko **actually successful execution version** se synchronize karna aur text parsing validate karna zaroori hai.

---

## 9. Final import order — All 9 tables

Foreign-key dependencies ki wajah se parent/reference tables pehle import ki. Order yeh tha:

| Sequence | MySQL table | Final SQL rows |
|---:|---|---:|
| 1 | `customers` | 99,441 |
| 2 | `sellers` | 3,095 |
| 3 | `product_category_name_translation` | 71 |
| 4 | `products` | 32,951 |
| 5 | `geolocation` | 1,000,163 |
| 6 | `orders` | 99,441 |
| 7 | `order_items` | 112,650 |
| 8 | `order_payments` | 103,886 |
| 9 | `order_reviews` | 99,224 |
| | **Total rows across tables** | **1,550,922** |

**Important:** 1,550,922 rows ka matlab 1.55 million distinct orders nahi hai. Yeh **nine tables ki row counts ka combined total** hai. Same business order ka data multiple related tables mein available hai.

Customer, order aur order-item counts maine source-side Excel checks ke saath compare kiye. Baaki tables ke final counts SQL se mile; har source row ke values ka exhaustive comparison nahi hua.

### Final row-count query

```sql
USE olist_sql_project;

SELECT 'customers' AS table_name, COUNT(*) AS total_rows FROM customers
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'product_category_name_translation', COUNT(*) FROM product_category_name_translation
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM order_reviews;
```

---

## 10. SQL data-quality checks after import

Step 03 ka raw CSV audit pehle Excel / Power Query mein kiya tha. Tables import hone ke baad maine **`03_Data_Quality_Checks.sql`** se SQL checks run kiye aur results compare kiye.

| SQL validation | Actual result | Interpretation |
|---|---:|---|
| Delivered orders missing actual delivery timestamp | **8** | Known exception; flag and preserve |
| Canceled orders with actual delivery timestamp | **6** | Known status/timestamp inconsistency; preserve |
| Duplicate `order_id` in `orders` | **0** | No duplicate order IDs |
| Orphan order-item rows | **0** | No unmatched order-item parent IDs |
| Orphan payments | **0** | No unmatched payment parent IDs |
| Orphan reviews | **0** | No unmatched review parent IDs |
| Invalid review scores | **0** | No NULL/out-of-1–5 scores under tested rule |
| Invalid/negative item prices | **0** | No errors under tested price rule |
| Invalid/negative payment amounts | **0** | No errors under tested payment rule |

**Important:** Saare checks run hue aur results record hue. Pehle do checks ka nonzero result **known anomalies** hain, failed import ka automatic proof nahi. Baaki seven checks mein flagged records **0** aaye. Isko '100% dataset error-free' claim nahi karna chahiye.

### Why validation mattered

- Orders aur order-items ke relationships genuine hain ya nahi — check hua.
- Source audit se known missing dates aur unusual canceled-with-delivery cases SQL mein reproduce hue.
- Later analyses ke liye valid relationships aur clean order counts ki baseline mili.

Later **Step 07** validation mein overall delivered / eligible / late totals, JOIN fan-out aur review KPIs bhi independently reconcile kiye gaye. Woh `07_Validation_Queries.sql` ka separate scope hai.

---

## 11. What I learned from this step

1. **Slow GUI import ke alternative** ke taur par `LOAD DATA LOCAL INFILE` seekha.
2. Server permission aur client connection option **dono configure** karne pade.
3. Foreign keys ki wajah se **correct table import order** important hai.
4. `IGNORE 1 LINES`, delimiter, quote, escape, newline aur NULL handling ko blindly copy nahi karna chahiye.
5. Agar import mein 1 row bhi missing ho, toh **count + ID-level investigation** useful hoti hai.
6. Raw data ko directly modify karne ke bajaye issue document aur database-side correction verify ki.
7. **Row counts match hona ek check hai, complete data-integrity proof nahi.**

### If I explain this in an interview

> “I created a nine-table relational MySQL database for a real e-commerce dataset. Initially I tried MySQL Workbench's import wizard, but it was too slow for the volume. I switched to `LOAD DATA LOCAL INFILE`, configured server and client permissions, and imported approximately 1.55 million rows across nine tables. During reconciliation, I found one missing initial record each in customers and sellers, investigated and restored them, then verified final counts. I also reproduced known order-data issues and checked referential integrity through SQL. I documented the remaining CSV text-parsing limitations rather than claiming everything was flawless.”

---

## 12. Final status and handoff

| Project step | Status |
|---|---|
| Step 04 — Database + 9 table structures | **Completed** |
| Step 05 — Import 9 CSV files + record-count checks | **Completed** |
| Step 03 (post-import) — 9 SQL quality checks | **Completed** (2 documented anomalies) |
| Step 06 — Seven SQL business analyses | **Completed** |
| Step 07 — Core results validation | **Completed** |
| **Current:** Step 08 — AI-Assisted Insights | **Next / In progress** |

**Open technical limitations to keep visible:** Review comment-text parsing not independently certified; every source field was not compared row-by-row; final GitHub import script should be aligned with the SQL that actually ran successfully. These do not undo the completed import, but should remain explicit in the portfolio notes.

**My takeaway:** Real data analytics mein import karna first task hai; correct aur traceable import ko verify karna equally important hai. Ab mere paas MySQL mein analysis ke liye 9 populated, related Olist tables hain.
