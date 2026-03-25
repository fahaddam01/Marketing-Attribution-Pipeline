-- dim_donors.sql
-- Donor dimension. One row per unique donor.
-- Calculates acquisition channel (first touch), LTV, and retention signals.

with donations as (
    select * from {{ ref('stg_donations') }}
),

attribution as (
    select * from {{ ref('int_session_attribution') }}
),

-- First-touch channel per donor
first_touch as (
    select
        donor_id,
        channel_group as acquisition_channel,
        campaign_name as acquisition_campaign,
        session_date  as acquisition_session_date
    from attribution
    where session_rank_first = 1
    qualify row_number() over (partition by donor_id order by donated_at asc) = 1
),

-- Donor-level aggregates
donor_agg as (
    select
        donor_id,
        min(donated_at)                                             as first_donation_date,
        max(donated_at)                                             as last_donation_date,
        count(distinct donation_id)                                 as lifetime_donation_count,
        sum(gross_amount)                                           as lifetime_gross_amount,
        sum(net_amount)                                             as lifetime_net_amount,
        avg(gross_amount)                                           as avg_donation_amount,
        countif(is_recurring)                                       as recurring_gift_count,
        count(distinct date_trunc(donated_at, year))                as active_years

    from donations
    group by donor_id
),

final as (
    select
        da.donor_id,
        da.first_donation_date,
        da.last_donation_date,
        da.lifetime_donation_count,
        da.lifetime_gross_amount,
        da.lifetime_net_amount,
        round(da.avg_donation_amount, 2)                            as avg_donation_amount,
        da.recurring_gift_count,
        da.active_years,
        ft.acquisition_channel,
        ft.acquisition_campaign,
        ft.acquisition_session_date,

        -- Derived signals
        date_diff(current_date(), cast(da.last_donation_date as date), day) as days_since_last_donation,
        case
            when da.lifetime_gross_amount >= 1000 then 'major'
            when da.lifetime_gross_amount >= 250  then 'mid'
            when da.lifetime_gross_amount >= 50   then 'small'
            else 'micro'
        end                                                         as donor_tier,
        da.recurring_gift_count > 0                                 as is_recurring_donor,
        current_timestamp()                                         as _updated_at

    from donor_agg da
    left join first_touch ft using (donor_id)
)

select * from final
