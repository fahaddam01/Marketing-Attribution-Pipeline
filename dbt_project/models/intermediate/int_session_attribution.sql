-- int_session_attribution.sql
-- Joins sessions to donations using UTM parameters and time windows.
-- Applies three attribution models: first-touch, last-touch, linear.
-- A session is "attributed" if a donation occurred within the conversion_window.

with sessions as (
    select * from {{ ref('stg_ga4_sessions') }}
),

donations as (
    select * from {{ ref('stg_donations') }}
),

-- Find all sessions that preceded a donation from the same UTM campaign
session_donation_pairs as (
    select
        d.donation_id,
        d.donor_id,
        d.donated_at,
        d.gross_amount,
        d.net_amount,
        d.utm_campaign,
        s.session_date,
        s.source,
        s.medium,
        s.campaign_name,
        s.channel_group,
        date_diff(cast(d.donated_at as date), s.session_date, day) as days_to_conversion,
        row_number() over (
            partition by d.donation_id
            order by s.session_date asc
        )                                                           as session_rank_first,
        row_number() over (
            partition by d.donation_id
            order by s.session_date desc
        )                                                           as session_rank_last,
        count(*) over (partition by d.donation_id)                  as total_touchpoints

    from donations d
    join sessions s
        on s.campaign_name = d.utm_campaign
        and s.session_date between
            date_sub(cast(d.donated_at as date), interval {{ var('attribution_window_days', 30) }} day)
            and cast(d.donated_at as date)
),

-- Compute attribution weight per model
attributed as (
    select
        donation_id,
        donor_id,
        donated_at,
        gross_amount,
        net_amount,
        session_date,
        source,
        medium,
        campaign_name,
        channel_group,
        days_to_conversion,
        total_touchpoints,

        -- First-touch: full credit to the first session
        case when session_rank_first = 1 then 1.0 else 0.0 end     as first_touch_weight,

        -- Last-touch: full credit to the last session before conversion
        case when session_rank_last = 1 then 1.0 else 0.0 end      as last_touch_weight,

        -- Linear: equal credit to all touchpoints
        safe_divide(1.0, total_touchpoints)                         as linear_weight

    from session_donation_pairs
)

select * from attributed
