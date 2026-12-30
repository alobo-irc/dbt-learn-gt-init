-- Import CTEs

with customers as (
    select * from {{ ref('stg_customers') }}

),

orders as (
    select * from {{ ref('int_orders') }}

),

customer_orders as (
    select 
        orders.*,
        customers.full_name,
        customers.surname,
        customers.givenname,

        --customer level aggregations
        min(order_date) over (partition by orders.customer_id) as first_order_date,

        min(valid_order_date) over (partition by orders.customer_id) as first_non_returned_order_date,

        max(valid_order_date) over (partition by orders.customer_id) as most_recent_non_returned_order_date,

        count(*) over (partition by orders.customer_id) as order_count,

        COALESCE(count(case when orders.valid_order_date is not null then 1 end),0) as non_returned_order_count,

        sum(
            case 
                when orders.valid_order_date is not null 
                then orders.order_value_dollars
                else 0
            end) as total_lifetime_value,
        sum(case 
            when orders.valid_order_date is not null
            then orders.order_value_dollars
            else 0 
            end) 
            /
            NULLIF(count(case when orders.valid_order_date is not null then 1 end),0) 
            as avg_non_returned_order_value,
        array_agg(distinct orders.order_id) over (partition by orders.customer_id) as order_ids


    from orders
    inner join customers
    on orders.customer_id = customers.customer_id
)

customer_order_history as (

    select
        customers.customer_id,
        customers.full_name,
        customers.surname,
        customers.givenname,
       

    from  orders

    join  customers
    on orders.customer_id = customers.customer_id

    group by customers.customer_id, customers.full_name, customers.surname, customers.givenname

),

--Final CTE

final as (

select

    orders.order_id,
    orders.customer_id as customer_id,
    customers.surname,
    customers.givenname,
    first_order_date,
    order_count,
    total_lifetime_value,
    orders.order_value_dollars, -- pay attention here while auditing
    orders.order_status,
    orders.payment_status

from orders as orders

join  customers
on orders.customer_id = customers.customer_id

join  customer_order_history
on orders.customer_id = customer_order_history.customer_id


group by all
)

--Final Select

select * from final 