/*practising incremental modelling*/

{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='order_id'
    )
}}

with orders as (
    select * from {{ ref('stg_jaffle_shop__orders') }}

),

payments as (
    select * from {{ ref('stg_stripe__payments') }}
),

order_payments as (
    select
        order_id,
        sum(case when status = 'success' then amount end) as amount
    from payments
    group by 1
),

final as (
    select
        orders.order_id,
        orders.customer_id,
        orders.order_date,
        coalesce(order_payments.amount, 0) as amount
    from orders
    left join order_payments using (order_id)
)

select * from final

{% if is_incremental() %}
where order_date >= (
    select coalesce(max(order_date), cast('1900-01-01' as date))
    from {{ this }}
)
{% endif %}