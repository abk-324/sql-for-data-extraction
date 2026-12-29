-- 1. Fundamentals: Region summary
SELECT
    region,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(quantity * unit_price), 2) AS gross_revenue
FROM sales
WHERE status = 'completed'
GROUP BY region
HAVING SUM(quantity * unit_price) > 0
ORDER BY gross_revenue DESC;

-- 2. View + CTE + Window functions
DROP VIEW IF EXISTS vw_monthly_product_sales;
CREATE VIEW vw_monthly_product_sales AS
WITH monthly_rev AS (
    SELECT
        strftime('%Y-%m', order_date) AS sales_month,
        product_id,
        product_name,
        category,
        SUM(quantity * unit_price) AS revenue
    FROM sales
    WHERE status = 'completed'
    GROUP BY 1, 2, 3, 4
)
SELECT
    sales_month,
    product_id,
    product_name,
    category,
    ROUND(revenue, 2) AS revenue,
    ROW_NUMBER() OVER (PARTITION BY sales_month ORDER BY revenue DESC) AS rn_in_month,
    RANK() OVER (PARTITION BY sales_month ORDER BY revenue DESC) AS rank_in_month,
    LAG(ROUND(revenue, 2)) OVER (PARTITION BY product_id ORDER BY sales_month) AS prev_month_revenue,
    LEAD(ROUND(revenue, 2)) OVER (PARTITION BY product_id ORDER BY sales_month) AS next_month_revenue
FROM monthly_rev;

-- Q1: Top 5 products by sales
SELECT product_name, ROUND(SUM(revenue), 2) AS total_revenue
FROM vw_monthly_product_sales
GROUP BY product_name
ORDER BY total_revenue DESC
LIMIT 5;

-- Q2: Monthly sales trend & MoM growth %
WITH monthly AS (
    SELECT sales_month, SUM(revenue) AS monthly_revenue
    FROM vw_monthly_product_sales
    GROUP BY sales_month
)
SELECT
    sales_month,
    ROUND(monthly_revenue, 2) AS monthly_revenue,
    ROUND(
        100.0 * (monthly_revenue - LAG(monthly_revenue) OVER (ORDER BY sales_month))
        / NULLIF(LAG(monthly_revenue) OVER (ORDER BY sales_month), 0),
        2
    ) AS mom_growth_pct
FROM monthly
ORDER BY sales_month;

-- Q3: Customer segmentation by spend
WITH cust_spend AS (
    SELECT customer_id, SUM(quantity * unit_price) AS total_spend
    FROM sales
    WHERE status = 'completed'
    GROUP BY customer_id
)
SELECT
    CASE
        WHEN total_spend >= 2500 THEN 'High Value'
        WHEN total_spend >= 1000 THEN 'Mid Value'
        ELSE 'Low Value'
    END AS segment,
    COUNT(*) AS customers,
    ROUND(SUM(total_spend), 2) AS total_revenue
FROM cust_spend
GROUP BY segment
ORDER BY total_revenue DESC;

-- Q4: Repeat vs one-time customers
WITH orders_per_customer AS (
    SELECT customer_id, COUNT(DISTINCT order_id) AS order_count
    FROM sales
    WHERE status = 'completed'
    GROUP BY customer_id
)
SELECT
    CASE WHEN order_count > 1 THEN 'Repeat' ELSE 'One-Time' END AS customer_type,
    COUNT(*) AS customers
FROM orders_per_customer
GROUP BY customer_type;

-- Q5: Monthly Average Order Value (AOV)
SELECT
    strftime('%Y-%m', order_date) AS sales_month,
    ROUND(SUM(quantity * unit_price) * 1.0 / COUNT(DISTINCT order_id), 2) AS aov
FROM sales
WHERE status = 'completed'
GROUP BY 1
ORDER BY 1;

-- Q6: Top 3 products per month
SELECT sales_month, product_name, revenue, rank_in_month
FROM vw_monthly_product_sales
WHERE rank_in_month <= 3
ORDER BY sales_month, rank_in_month;

-- Q7: Category revenue share (%)
WITH cat_rev AS (
    SELECT category, SUM(quantity * unit_price) AS rev
    FROM sales
    WHERE status = 'completed'
    GROUP BY category
)
SELECT
    category,
    ROUND(rev, 2) AS revenue,
    ROUND(100.0 * rev / SUM(rev) OVER (), 2) AS share_pct
FROM cat_rev
ORDER BY revenue DESC;

-- Q8: Inactive customers (> 45 days since dataset max order date)
WITH max_dt AS (
    SELECT MAX(date(order_date)) AS ref_date FROM sales WHERE status = 'completed'
)
SELECT
    s.customer_id,
    MAX(date(s.order_date)) AS last_order_date
FROM sales s
CROSS JOIN max_dt
WHERE s.status = 'completed'
GROUP BY s.customer_id, max_dt.ref_date
HAVING julianday(max_dt.ref_date) - julianday(MAX(date(s.order_date))) > 45
ORDER BY last_order_date ASC;

-- Q9: High-volume orders (units >= 8)
SELECT
    order_id,
    SUM(quantity) AS total_units,
    ROUND(SUM(quantity * unit_price), 2) AS order_total
FROM sales
WHERE status = 'completed'
GROUP BY order_id
HAVING SUM(quantity) >= 8
ORDER BY total_units DESC
LIMIT 10;

-- Q10: Running cumulative revenue
WITH daily AS (
    SELECT date(order_date) AS dt, SUM(quantity * unit_price) AS rev
    FROM sales
    WHERE status = 'completed'
    GROUP BY 1
)
SELECT
    dt,
    ROUND(rev, 2) AS daily_revenue,
    ROUND(SUM(rev) OVER (ORDER BY dt), 2) AS cumulative_revenue
FROM daily
ORDER BY dt;
