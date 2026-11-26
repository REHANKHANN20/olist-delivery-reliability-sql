SELECT COUNT(*) AS total_tables
FROM customers, geolocation, order_items, order_payments, order_reviews, orders, product_category_name_translation, products, sellers;

LOAD DATA LOCAL INFILE 'D:/study time/SQL/Olist_SQL_Project/Stage7_Olist_SQL_Project/Olist_Raw_Data/archive/olist_customers_dataset.csv'
INTO TABLE customers CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, @customer_state)
SET customer_state = NULLIF(TRIM(TRAILING '\r' FROM @customer_state), '');

SHOW COUNT(*) WARNINGS; SELECT COUNT(*) AS total_customers FROM customers;
SELECT COUNT(*) AS total_rows, COUNT(DISTINCT customer_id) AS unique_customers FROM customers;
SELECT customer_id FROM customers WHERE customer_id IN ('PASTE_FIRST_CUSTOMER_ID','PASTE_LAST_CUSTOMER_ID');
SELECT customer_id, customer_unique_id FROM customers LIMIT 5;
SELECT MIN(CHAR_LENGTH(customer_id)) AS min_id_length,
       MAX(CHAR_LENGTH(customer_id)) AS max_id_length,
       COUNT(*) AS total_records FROM customers;
SELECT COUNT(*) AS first_customer_exists FROM customers WHERE customer_id = '06b8999e2fba1a1fbc88172c00ba8bc7';
SELECT COUNT(*) AS last_customer_exists FROM customers WHERE customer_id = '274fa6071e5e17fe303b9748641082c8'; 

#ohh so 1st row are missed in the data import ke time use insert karke aage badh te hai
INSERT INTO customers ( customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state)
VALUES ('06b8999e2fba1a1fbc88172c00ba8bc7','861eff4711a542e4b93843c6dd7febb0','14409','franca','SP');
select count(*) as total_cust, count(distinct customer_id) as uniqe_cust from customers;
SHOW COUNT(*) WARNINGS;

SELECT COUNT(*) AS total_sellers, COUNT(DISTINCT seller_id) AS unique_sellers FROM sellers;

SELECT 'customers' AS tbl, COUNT(*) AS rows_loaded FROM customers
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'product_category_name_translation', COUNT(*) FROM product_category_name_translation
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM order_reviews;

-- 2. SELLERS (parent)
LOAD DATA LOCAL INFILE 'D:/study time/SQL/Olist_SQL_Project/Stage7_Olist_SQL_Project/Olist_Raw_Data/archive/olist_sellers_dataset.csv'
INTO TABLE sellers CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(seller_id, seller_zip_code_prefix, seller_city, @seller_state)
SET seller_state = NULLIF(TRIM(TRAILING '\r' FROM @seller_state), '');
SHOW COUNT(*) WARNINGS;
SHOW WARNINGS LIMIT 20;
SELECT COUNT(*) AS total_rows, COUNT(DISTINCT seller_id) AS unique_ids FROM sellers;

SELECT seller_id FROM sellers WHERE seller_id IN ('PASTE_FIRST_CUSTOMER_ID','PASTE_LAST_CUSTOMER_ID');
SELECT seller_id FROM sellers LIMIT 5;
SELECT MIN(CHAR_LENGTH(seller_id)) AS min_id_length,
       MAX(CHAR_LENGTH(seller_id)) AS max_id_length,
       COUNT(*) AS total_records FROM sellers;
SELECT COUNT(*) AS first_customer_exists FROM sellers WHERE seller_id = '3442f8959a84dea7ee197c632cb2df15';
SELECT COUNT(*) AS last_customer_exists FROM sellers WHERE seller_id = '9e25199f6ef7e7c347120ff175652c3b'; 

INSERT INTO sellers ( seller_id, seller_zip_code_prefix, seller_city, seller_state)
VALUES ('3442f8959a84dea7ee197c632cb2df15','13023','campinas','SP');
SELECT COUNT(*) FROM sellers;

LOAD DATA LOCAL INFILE 'D:/study time/SQL/Olist_SQL_Project/Stage7_Olist_SQL_Project/Olist_Raw_Data/archive/product_category_name_translation.csv'
INTO TABLE product_category_name_translation CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(product_category_name, @english)
SET product_category_name_english = NULLIF(TRIM(TRAILING '\r' FROM @english), '');
SHOW COUNT(*) WARNINGS;
SELECT COUNT(*) AS total_categories FROM product_category_name_translation;

LOAD DATA LOCAL INFILE 'D:/study time/SQL/Olist_SQL_Project/Stage7_Olist_SQL_Project/Olist_Raw_Data/archive/olist_products_dataset.csv'
INTO TABLE products CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(product_id, @category, @name_len, @description_len, @photos,
 @weight, @length_cm, @height_cm, @width_cm)
SET product_category_name = NULLIF(@category, ''),
    product_name_lenght = NULLIF(@name_len, ''),
    product_description_lenght = NULLIF(@description_len, ''),
    product_photos_qty = NULLIF(@photos, ''),
    product_weight_g = NULLIF(@weight, ''),
    product_length_cm = NULLIF(@length_cm, ''),
    product_height_cm = NULLIF(@height_cm, ''),
    product_width_cm = NULLIF(TRIM(TRAILING '\r' FROM @width_cm), '');
SHOW COUNT(*) WARNINGS;
SELECT COUNT(*) AS total_categories FROM products;

LOAD DATA LOCAL INFILE 'D:/study time/SQL/Olist_SQL_Project/Stage7_Olist_SQL_Project/Olist_Raw_Data/archive/olist_geolocation_dataset.csv'
INTO TABLE geolocation CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(geolocation_zip_code_prefix, @lat, @lng, geolocation_city, @geo_state)
SET geolocation_lat = NULLIF(@lat, ''),
    geolocation_lng = NULLIF(@lng, ''),
    geolocation_state = NULLIF(TRIM(TRAILING '\r' FROM @geo_state), '');
SHOW COUNT(*) WARNINGS;

LOAD DATA LOCAL INFILE 'D:/study time/SQL/Olist_SQL_Project/Stage7_Olist_SQL_Project/Olist_Raw_Data/archive/olist_orders_dataset.csv'
INTO TABLE orders CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY ''
LINES TERMINATED BY '\n' IGNORE 1 LINES
(order_id, customer_id, order_status, @purchase, @approved, @carrier,
 @customer_delivery, @estimated_delivery)
SET order_purchase_timestamp = NULLIF(@purchase, ''),
    order_approved_at = NULLIF(@approved, ''),
    order_delivered_carrier_date = NULLIF(@carrier, ''),
    order_delivered_customer_date = NULLIF(@customer_delivery, ''),
    order_estimated_delivery_date = NULLIF(TRIM(TRAILING '\r' FROM @estimated_delivery), '');
SHOW COUNT(*) WARNINGS;

LOAD DATA LOCAL INFILE 'D:/study time/SQL/Olist_SQL_Project/Stage7_Olist_SQL_Project/Olist_Raw_Data/archive/olist_order_items_dataset.csv'
INTO TABLE order_items
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, order_item_id, product_id, seller_id,
 @shipping_limit, @price, @freight)
SET
    shipping_limit_date = NULLIF(@shipping_limit, ''),
    price = NULLIF(@price, ''),
    freight_value = NULLIF(TRIM(TRAILING '\r' FROM @freight), '');
SHOW COUNT(*) WARNINGS;

LOAD DATA LOCAL INFILE 'D:/study time/SQL/Olist_SQL_Project/Stage7_Olist_SQL_Project/Olist_Raw_Data/archive/olist_order_reviews_dataset.csv'
INTO TABLE order_reviews
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY ''
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(review_id, order_id, @review_score,
 @title, @message, @creation, @answer)
SET
    review_score = NULLIF(@review_score, ''),
    review_comment_title = NULLIF(@title, ''),
    review_comment_message = NULLIF(@message, ''),
    review_creation_date = NULLIF(@creation, ''),
    review_answer_timestamp =
NULLIF(TRIM(TRAILING '\r' FROM @answer), '');
SHOW COUNT(*) WARNINGS;

SELECT 'customers' AS tbl, COUNT(*) AS rows_loaded FROM customers
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'product_category_name_translation', COUNT(*) FROM product_category_name_translation
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM order_reviews;

# so data import done