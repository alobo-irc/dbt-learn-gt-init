-- Import CTEs

with customers as (
    select * from {{ ref('stg_customers') }}

),

orders as (
    select * from {{ ref('stg_orders') }}

),

payments as (
    select * from {{ ref('stg_payments') }}
    where payment_status != 'fail'

),



---------------------------
order_totals as (
    select 
        order_id,
        payment_status,
        sum(payment_amount) as order_value_dollars
    from payments
    group by order_id, payment_status
),

order_values_joined as (
    select
        orders.order_id,
        orders.customer_id,
        orders.order_status,
        order_totals.payment_status,
        order_totals.order_value_dollars
    from orders

    left outer join order_totals
    on orders.order_id = order_totals.order_id

),






---------------------------




customer_order_history as (

    select
        customers.customer_id,
        customers.full_name,
        customers.surname,
        customers.givenname,
        min(order_date) as first_order_date,
        min(
            case 
                when orders.order_status NOT IN ('returned','return_pending') 
                then order_date end) 
            as first_non_returned_order_date,
        max(
            case 
                when orders.order_status NOT IN ('returned','return_pending') 
                then order_date end) 
            as most_recent_non_returned_order_date,

        COALESCE(max(user_order_seq),0) as order_count,
        COALESCE(count(case when orders.order_status != 'returned' then 1 end),0) as non_returned_order_count,
        sum(
            case 
                when orders.order_status NOT IN ('returned','return_pending') 
                then c.payment_amount
                else 0
            end) as total_lifetime_value,
        sum(case 
            when orders.order_status NOT IN ('returned','return_pending') 
            then c.payment_amount
            else 0 
            end)
            /
            NULLIF(count(case when orders.order_status NOT IN ('returned','return_pending') then 1 end),0) 
            as avg_non_returned_order_value,
        array_agg(distinct orders.order_id) as order_ids

    from  orders

    join  customers
    on orders.customer_id = customers.customer_id

    left outer join payments c
    on orders.order_id = c.order_id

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
    payments.payment_amount as order_value_dollars, -- pay attention here while auditing
    orders.order_status,
    payments.payment_status

from orders as orders

join  customers
on orders.customer_id = customers.customer_id

join  customer_order_history
on orders.customer_id = customer_order_history.customer_id

left outer join payments
on orders.order_id = payments.order_id


group by all
)

--Final Select

select * from final 