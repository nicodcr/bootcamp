-- Clase 15 - Explorar Northwind y armar el modelo estrella (OLAP)
-- Base: northwind (Postgres de Docker)

-- =========================================================
-- 1. Conocer Northwind con consultas
-- =========================================================

-- 1) Todos los clientes
SELECT *
FROM customers;

-- 2) Nombre de producto y precio unitario
SELECT product_name, unit_price
FROM products;

-- 3) Productos con precio mayor a 50
SELECT product_name, unit_price
FROM products
WHERE unit_price > 50;

-- 4) Clientes ordenados por pais
SELECT company_name, country
FROM customers
ORDER BY country;

-- 5) Cantidad total de pedidos
SELECT COUNT(*) AS total_pedidos
FROM orders;

-- 6) Productos con stock bajo (menos de 10 unidades)
SELECT product_name, units_in_stock
FROM products
WHERE units_in_stock < 10;

-- 7) JOIN simple: productos y su proveedor
SELECT p.product_name, s.company_name AS proveedor
FROM products p
JOIN suppliers s ON p.supplier_id = s.supplier_id;

-- 8) JOIN con filtro: productos caros y su categoria
SELECT p.product_name, c.category_name, p.unit_price
FROM products p
JOIN categories c ON p.category_id = c.category_id
WHERE p.unit_price > 50;

-- 9) JOIN multiple: pedidos con cliente y empleado
SELECT o.order_id,
       c.company_name AS cliente,
       e.first_name || ' ' || e.last_name AS empleado
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN employees e ON o.employee_id = e.employee_id;

-- 10) JOIN multiple con filtro: pedidos enviados a Alemania
SELECT c.company_name AS cliente,
       p.product_name,
       od.quantity,
       o.ship_country
FROM orders o
JOIN customers c      ON o.customer_id = c.customer_id
JOIN order_details od ON o.order_id = od.order_id
JOIN products p       ON od.product_id = p.product_id
WHERE o.ship_country = 'Germany';

-- 11) SELF JOIN: cada empleado y su jefe
SELECT e.first_name || ' ' || e.last_name AS empleado,
       j.first_name || ' ' || j.last_name AS jefe
FROM employees e
LEFT JOIN employees j ON e.reports_to = j.employee_id
ORDER BY jefe, empleado;

-- 12) Cuanto vendimos por categoria (modelo transaccional)
SELECT c.category_name,
       ROUND(SUM(od.quantity * od.unit_price * (1 - od.discount))::numeric, 2) AS total_ventas
FROM order_details od
JOIN products p   ON od.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
GROUP BY c.category_name
ORDER BY total_ventas DESC;

-- =========================================================
-- 3. Schema analitico
-- =========================================================

DROP SCHEMA IF EXISTS northwind_olap CASCADE;
CREATE SCHEMA IF NOT EXISTS northwind_olap;

-- =========================================================
-- 4. Tabla de hechos: fact_sales (una fila por linea de pedido)
-- =========================================================

CREATE TABLE northwind_olap.fact_sales AS
SELECT
    od.order_id,
    o.order_date,
    o.customer_id,
    o.employee_id,
    o.ship_via AS shipper_id,
    od.product_id,
    od.quantity,
    od.unit_price,
    od.discount,
    (od.quantity * od.unit_price * (1 - od.discount))::numeric(10,2) AS total_amount
FROM public.order_details od
JOIN public.orders o ON od.order_id = o.order_id;

SELECT * FROM northwind_olap.fact_sales LIMIT 10;

-- Validacion: el JOIN 1:N no pierde ni duplica filas
SELECT
    (SELECT COUNT(*) FROM public.order_details)     AS lineas_origen,
    (SELECT COUNT(*) FROM northwind_olap.fact_sales) AS lineas_fact;

-- =========================================================
-- 5. Dimensiones
-- =========================================================

CREATE TABLE northwind_olap.dim_customer AS
SELECT
    customer_id,
    company_name,
    contact_name,
    country,
    city,
    region
FROM public.customers;

-- dim_product desnormaliza products + categories + suppliers
CREATE TABLE northwind_olap.dim_product AS
SELECT
    p.product_id,
    p.product_name,
    c.category_name,
    s.company_name AS supplier_name
FROM public.products p
LEFT JOIN public.categories c ON p.category_id = c.category_id
LEFT JOIN public.suppliers s  ON p.supplier_id = s.supplier_id;

CREATE TABLE northwind_olap.dim_employee AS
SELECT
    employee_id,
    first_name,
    last_name,
    title,
    city,
    country
FROM public.employees;

CREATE TABLE northwind_olap.dim_shipper AS
SELECT
    shipper_id,
    company_name AS shipper_name
FROM public.shippers;

CREATE TABLE northwind_olap.dim_date AS
SELECT DISTINCT
    order_date::date AS date_key,
    EXTRACT(YEAR FROM order_date)::int    AS year,
    EXTRACT(QUARTER FROM order_date)::int AS quarter,
    EXTRACT(MONTH FROM order_date)::int   AS month,
    TO_CHAR(order_date, 'FMMonth')        AS month_name,
    EXTRACT(DAY FROM order_date)::int     AS day,
    EXTRACT(DOW FROM order_date)::int     AS weekday,      -- 0 = domingo ... 6 = sabado
    TO_CHAR(order_date, 'FMDay')          AS weekday_name
FROM public.orders
WHERE order_date IS NOT NULL;

-- Resultado: tablas del schema northwind_olap
\dt northwind_olap.*

-- =========================================================
-- 6. Consultas analiticas sobre el modelo estrella
-- =========================================================

-- Ventas por categoria (un solo JOIN)
SELECT
    p.category_name,
    SUM(f.total_amount) AS total_sales
FROM northwind_olap.fact_sales f
JOIN northwind_olap.dim_product p ON f.product_id = p.product_id
GROUP BY p.category_name
ORDER BY total_sales DESC;

-- Ventas totales por producto
SELECT
    p.product_name,
    SUM(f.total_amount) AS total_sales
FROM northwind_olap.fact_sales f
JOIN northwind_olap.dim_product p ON f.product_id = p.product_id
GROUP BY p.product_name
ORDER BY total_sales DESC;

-- Ventas por pais del cliente
SELECT
    c.country,
    SUM(f.total_amount) AS total_sales
FROM northwind_olap.fact_sales f
JOIN northwind_olap.dim_customer c ON f.customer_id = c.customer_id
GROUP BY c.country
ORDER BY total_sales DESC;

-- Ventas por empleado
SELECT
    e.first_name || ' ' || e.last_name AS employee_name,
    SUM(f.total_amount) AS total_sales,
    COUNT(DISTINCT f.order_id) AS orders_handled
FROM northwind_olap.fact_sales f
JOIN northwind_olap.dim_employee e ON f.employee_id = e.employee_id
GROUP BY employee_name
ORDER BY total_sales DESC;

-- Ventas mensuales
SELECT
    d.year,
    d.month,
    d.month_name,
    SUM(f.total_amount) AS total_sales
FROM northwind_olap.fact_sales f
JOIN northwind_olap.dim_date d ON f.order_date = d.date_key
GROUP BY d.year, d.month, d.month_name
ORDER BY d.year, d.month;

-- Top 10 clientes
SELECT
    c.company_name AS customer,
    SUM(f.total_amount) AS total_sales
FROM northwind_olap.fact_sales f
JOIN northwind_olap.dim_customer c ON f.customer_id = c.customer_id
GROUP BY c.company_name
ORDER BY total_sales DESC
LIMIT 10;

-- Ventas por empresa de envio
SELECT
    s.shipper_name,
    SUM(f.total_amount) AS total_sales,
    COUNT(DISTINCT f.order_id) AS total_orders
FROM northwind_olap.fact_sales f
JOIN northwind_olap.dim_shipper s ON f.shipper_id = s.shipper_id
GROUP BY s.shipper_name
ORDER BY total_sales DESC;
