# Clase 16 - Grafico en Metabase

KPI: clientes nuevos por mes (cuantos clientes hacen su primera compra cada mes).

Query sobre el schema northwind_olap de la clase 15:

```sql
-- clientes nuevos por mes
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
SELECT MAKE_DATE(m.year, m.month, 1) AS mes,
       COALESCE(n.clientes_nuevos, 0) AS clientes_nuevos
FROM (SELECT DISTINCT year, month FROM northwind_olap.dim_date) m
LEFT JOIN nuevos n USING (year, month)
ORDER BY mes;
```

![grafico](grafico_clientes_nuevos.png)

Justificacion: use linea porque la pregunta es como evoluciona en el tiempo. Se ve rapido que los clientes nuevos caen de 20 en jul-96 a casi 0 desde fines del 97. Una torta no sirve porque no es parte de un todo.
