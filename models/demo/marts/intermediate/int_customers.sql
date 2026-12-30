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
        min(order_date) over (partition by orders.customer_id) as customer_first_order_date,

        min(valid_order_date) over (partition by orders.customer_id) as customer_first_non_returned_order_date,

        max(valid_order_date) over (partition by orders.customer_id) as customer_most_recent_non_returned_order_date,

        count(*) over (partition by orders.customer_id) as customer_order_count,

        COALESCE(count(case when orders.valid_order_date is not null then 1 end),0) as customer_non_returned_order_count,

        sum(
            case 
                when orders.valid_order_date is not null 
                then orders.order_value_dollars
                else 0
            end) as customer_total_lifetime_value,


        array_agg(orders.order_id) over (partition by orders.customer_id) as customer_order_ids


    from orders
    inner join customers
    on orders.customer_id = customers.customer_id
    group by all
),

average_customer_order_totals as (
    select 
    customer_orders.*,
    customer_total_lifetime_value / customer_non_returned_order_count as avg_non_returned_order_value
    from customer_orders
)

select * from average_customer_order_totals
