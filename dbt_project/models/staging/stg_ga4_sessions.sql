-- stg_ga4_sessions.sql
-- Cleans and casts raw GA4 session data.
-- One row per date-source-medium-campaign combination.
-- No business logic here — that lives in intermediate models.

with source as (
    select * from {{ source('raw', 'raw_ga4_sessions') }}
),

cleaned as (
    select
        -- Keys
        cast(date as date)                                          as session_date,
        lower(trim(sessionsource))                                  as source,
        lower(trim(sessionmedium))                                  as medium,
        lower(trim(sessioncampaignname))                            as campaign_name,
        lower(trim(sessiondefaultchannelgroup))                     as channel_group,
        landingpage                                                 as landing_page,
        lower(trim(devicecategory))                                 as device_category,

        -- Metrics (cast + safe defaults)
        cast(sessions as int64)                                     as sessions,
        cast(engagedsessions as int64)                              as engaged_sessions,
        round(cast(bouncerate as float64), 4)                       as bounce_rate,
        round(cast(averagesessionduration as float64), 2)           as avg_session_duration_sec,
        cast(conversions as int64)                                  as conversions,
        round(cast(totalrevenue as float64), 2)                     as total_revenue_usd,

        -- Derived
        concat(
            cast(date as string), '_',
            coalesce(nullif(lower(trim(sessionsource)), '(none)'), 'direct'), '_',
            coalesce(nullif(lower(trim(sessionmedium)), '(none)'), 'none'), '_',
            coalesce(nullif(lower(trim(sessioncampaignname)), '(not set)'), 'unattributed')
        )                                                           as session_key,

        current_timestamp()                                         as _loaded_at

    from source
    where date is not null
)

select * from cleaned
