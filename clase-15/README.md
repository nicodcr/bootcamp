# Clase 15 - Desnormalizacion de Northwind (modelo estrella)

Replique los pasos de la clase sobre la base `northwind` del postgres de docker.

- `clase_15.sql`: consultas de exploracion (1 a 12), creacion del schema `northwind_olap` con la tabla de hechos y las dimensiones, y las consultas analiticas.
- `salida.txt`: salida completa de psql.

Como lo corri:

```
docker cp .\clase_15.sql my_postgres_bootcamp:/tmp/clase_15.sql
docker exec my_postgres_bootcamp psql -U myuser -d northwind -e -f /tmp/clase_15.sql > salida.txt
```

## Modelo estrella

- Hechos: `fact_sales`, una fila por linea de pedido (`orders` + `order_details`), con cantidad, precio, descuento y `total_amount`.
- Dimensiones: `dim_customer`, `dim_product` (junta products + categories + suppliers), `dim_employee`, `dim_shipper` y `dim_date` (armada con las fechas de los pedidos).

El flete (`orders.freight`) no va en `fact_sales` porque es por pedido y no por linea: si se repite en cada linea y se suma, se cuenta de mas.

Tablas creadas:

```
     Schema     |     Name     | Type  | Owner
----------------+--------------+-------+--------
 northwind_olap | dim_customer | table | myuser
 northwind_olap | dim_date     | table | myuser
 northwind_olap | dim_employee | table | myuser
 northwind_olap | dim_product  | table | myuser
 northwind_olap | dim_shipper  | table | myuser
 northwind_olap | fact_sales   | table | myuser
(6 rows)
```

Validacion del JOIN 1:N (no se pierden ni se duplican lineas):

```
 lineas_origen | lineas_fact
---------------+-------------
          2155 |        2155
```

## Algunos resultados

Ventas por categoria con el modelo estrella (un solo JOIN):

```
 category_name  | total_sales
----------------+-------------
 Beverages      |   267868.16
 Dairy Products |   234507.26
 Confections    |   167357.19
 Meat/Poultry   |   163022.37
 Seafood        |   131261.72
 Condiments     |   106047.09
 Produce        |    99984.57
 Grains/Cereals |    95744.59
```

Con la consulta 12 sobre el modelo transaccional Beverages da 267868.18. La diferencia de centavos es porque en `fact_sales` el monto se redondea por linea y en la 12 se redondea al final.

Ventas por empleado:

```
  employee_name   | total_sales | orders_handled
------------------+-------------+----------------
 Margaret Peacock |   232890.83 |            156
 Janet Leverling  |   202812.83 |            127
 Nancy Davolio    |   192107.57 |            123
 Andrew Fuller    |   166537.76 |             96
 Laura Callahan   |   126862.28 |            104
 Robert King      |   124568.24 |             72
 Anne Dodsworth   |    77308.05 |             43
 Michael Suyama   |    73913.13 |             67
 Steven Buchanan  |    68792.26 |             42
```

Ventas por empresa de envio:

```
   shipper_name   | total_sales | total_orders
------------------+-------------+--------------
 United Package   |   533547.60 |          326
 Federal Shipping |   383405.46 |          255
 Speedy Express   |   348839.89 |          249
```

El resto (por producto, por pais, mensuales y top 10 clientes) esta en `salida.txt`.
