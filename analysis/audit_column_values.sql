
{% set old_relation = adapter.get_relation(
      database = target.database,
      schema = target.schema,
      identifier = "customer_orders_legacy"
) -%}

{% set dbt_relation = ref('fct_customer_orders') %}

{% if execute %}

{{ audit_helper.compare_all_columns(
    a_relation = old_relation,
    b_relation = dbt_relation,
    primary_key = "order_id"
) }}
{% endif %}

------------------------------------------------
-- order_value_dollars audit -- this is now in my free databricks, in a notebook, but I will leave it here for posterity.  

/*with legacy as (
    select 
        order_id, 
        order_value_dollars
    from {{ ref('customer_orders_legacy') }}
),

refactored as (
    select 
        order_id, 
        order_value_dollars
    from {{ ref('fct_customer_orders') }}
)

select
    coalesce(legacy.order_id, refactored.order_id) as order_id,
    coalesce(legacy.order_value_dollars, refactored.order_value_dollars) as order_value_dollars,
    (legacy.order_id is not null) as in_legacy,
    (refactored.order_id is not null) as in_refactored
from legacy
full outer join refactored
on legacy.order_id = refactored.order_id
and legacy.order_value_dollars = refactored.order_value_dollars
where in_legacy != in_refactored
order by order_id
*/