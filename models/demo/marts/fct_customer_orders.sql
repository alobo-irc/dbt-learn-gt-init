-- Import CTEs

with raw_customers as (
    select * from {{ source('jaffle_shop', 'customers') }}

),

raw_orders as (
    select * from {{ source('jaffle_shop', 'orders') }}

),

raw_payments as (
    select * from {{ source('stripe', 'payments') }}

),

customers as (

      select
        id as customer_id,
        first_name as givenname,
        last_name as surname,
        first_name || ' ' || last_name as full_name
      from raw_customers

), 

-- Logical CTEs for transformation


a as (

      select
        row_number() over 
        (partition by user_id order by order_date, id) 
        as user_order_seq,
        *
      from raw_orders
    ),


customer_order_history as (

    select
        customers.customer_id,
        customers.full_name,
        customers.surname,
        customers.givenname,
        min(order_date) as first_order_date,
        min(
            case 
                when a.status NOT IN ('returned','return_pending') 
                then order_date end) 
            as first_non_returned_order_date,
        max(
            case 
                when a.status NOT IN ('returned','return_pending') 
                then order_date end) 
            as most_recent_non_returned_order_date,

        COALESCE(max(user_order_seq),0) as order_count,
        COALESCE(count(case when a.status != 'returned' then 1 end),0) as non_returned_order_count,
        sum(
            case 
                when a.status NOT IN ('returned','return_pending') 
                then ROUND(c.amount/100.0,2) else 0 end) 
            as total_lifetime_value,
        sum(case 
            when a.status NOT IN ('returned','return_pending') 
            then ROUND(c.amount/100.0,2) 
            else 0 
            end)
            /
            NULLIF(count(case when a.status NOT IN ('returned','return_pending') then 1 end),0) 
            as avg_non_returned_order_value,
        array_agg(distinct a.id) as order_ids

    from  a

    join  customers
    on a.user_id = customers.customer_id

    left outer join raw_payments c
    on a.id = c.orderid

    where a.status NOT IN ('pending') and c.status != 'fail'

    group by customers.customer_id, customers.full_name, customers.surname, customers.givenname

),

--Final CTE

final as (

select

    orders.id as order_id,
    orders.user_id as customer_id,
    customers.surname,
    customers.givenname,
    first_order_date,
    order_count,
    total_lifetime_value,
    round(amount/100.0,2) as order_value_dollars,
    orders.status as order_status,
    payments.status as payment_status

from raw_orders as orders

join  customers
on orders.user_id = customers.customer_id

join  customer_order_history
on orders.user_id = customer_order_history.customer_id

left outer join raw_payments payments
on orders.id = payments.id

where payments.status != 'fail'

group by all
)

--Final Select

select * from final 