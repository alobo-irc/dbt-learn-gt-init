# Jaffle Shop dbt practice project

This project targets Databricks using the `default` profile in
`~/.dbt/profiles.yml`. Keep the Databricks token in that profile or an
environment variable; do not commit credentials.

## Required source tables

The project expects these tables to be available to the configured Databricks
catalog:

- `raw.jaffle_shop.customers`
- `raw.jaffle_shop.orders`
- `raw.stripe.payments`

The source definitions live in `models/sources.yml`. Staging models normalize
the raw tables, and the customer and order models build on those staging
relations.

## Run the project

From the project directory:

```powershell
dbt debug
dbt parse
dbt build
```

`dbt build` runs the models, data tests, and snapshot. To run only the snapshot:

```powershell
dbt snapshot
```

If the Databricks connection fails, confirm that the profile's `host`,
`http_path`, and token match an active Databricks SQL Warehouse. The
`http_path` must be copied from that warehouse's connection details (typically
`/sql/1.0/warehouses/<warehouse-id>`).
