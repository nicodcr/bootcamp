-- KPI: clientes nuevos por mes
-- Un cliente cuenta como nuevo en el mes de su primera compra.
WITH primera_compra AS (
    SELECT customer_id, MIN(order_date) AS fecha
    FROM northwind_olap.fact_sales
    GROUP BY customer_id
),
nuevos AS (
    SELECT d.year, d.month, COUNT(*) AS clientes_nuevos
    FROM primera_compra pc
    JOIN northwind_olap.dim_date d ON d.date_key = pc.fecha
    GROUP BY d.year, d.month
)
SELECT
    MAKE_DATE(m.year, m.month, 1)   AS mes,
    COALESCE(n.clientes_nuevos, 0)  AS clientes_nuevos
FROM (SELECT DISTINCT year, month FROM northwind_olap.dim_date) m
LEFT JOIN nuevos n USING (year, month)
ORDER BY mes;
