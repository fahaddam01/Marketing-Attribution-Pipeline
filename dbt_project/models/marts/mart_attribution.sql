-- mart_attribution.sql
-- Final attribution mart powering the dashboard.
-- Surfaces first-touch, last-touch, and linear attribution side by side.
-- Grain: one row per donation per attributed session (for multi-touch)

with attribution as (
    select * from {{ ref('int_session_attribution') }}
),

donations as (
    select
        donation_id,
        platform,
        campaign_name,
        payment_method,
        is_recurring,
        donation_month,
        donation_year
    from {{ ref('stg_donations') }}
),

donors as (
    select * from {{ ref('dim_donors') }}
),

final as (
    select
        -- Keys
        a.donation_id,
        a.donor_id,
        d.platform,

        -- Attribution (all three models)
        a.channel_group                                             as attributed_channel,
        a.campaign_name                                             as attributed_campaign,
        a.source,
        a.medium,
        a.session_date                                              as attributed_session_date,
        a.days_to_conversion,
        a.total_touchpoints,

        -- Attribution weights
        a.first_touch_weight,
        a.last_touch_weight,
        a.linear_weight,

        -- Financials
        a.gross_amount,
        a.net_amount,
        round(a.net_amount * a.first_touch_weight, 2)               as first_touch_revenue,
        round(a.net_amount * a.last_touch_weight, 2)                as last_touch_revenue,
        round(a.net_amount * a.linear_weight, 2)                    as linear_revenue,

        -- Donation context
        d.is_recurring,
        d.donation_month,
        d.donation_year,
        a.donated_at,

        -- Donor context (from dim)
        dn.acquisition_channel,
        dn.first_donation_date,
        dn.lifetime_donation_count,
        dn.lifetime_gross_amount                                    as donor_ltv,

        current_timestamp()                                         as _updated_at

    from attribution a
    left join donations d using (donation_id)
    left join donors dn using (donor_id)
)

select * from final
