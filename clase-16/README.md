# Clase 16 - Grafico en Metabase

## KPI: clientes nuevos por mes

Cuantos clientes hacen su primera compra en cada mes. Sirve para ver si la empresa sigue sumando clientes o si las ventas dependen de los que ya tiene.

## Query

En Metabase (Nueva > Consulta SQL, base `Northwind DW`), sobre el schema `northwind_olap` que arme en la clase 15:

```sql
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
```

Los meses salen de `dim_date` con un LEFT JOIN para que los meses sin clientes nuevos aparezcan con 0 y no desaparezcan del grafico.

## Grafico

![Clientes nuevos por mes](grafico_clientes_nuevos.png)

## Justificacion

La pregunta es como evoluciono la llegada de clientes en el tiempo, y para eso la linea es la mejor opcion: se ve de un vistazo la caida de 20 clientes nuevos en julio de 1996 a casi 0 desde fines de 1997. Una torta no sirve porque no es parte de un todo, y un numero solo (89 clientes en total) esconde justamente esa tendencia.

Ojo al leerlo: julio de 1996 es el primer mes con datos, asi que ahi cuentan como nuevos clientes que quizas ya compraban antes. Y mayo de 1998 esta incompleto (los datos llegan al 6/5).
