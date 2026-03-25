-- stg_donations.sql
-- Standardizes raw donation records across Givebutter, Zeffy, and Authorize.net.
-- Unifies platform-specific field names into a single schema.

with givebutter as (
    select
        cast(transaction_id as string)                              as donation_id,
        'givebutter'                                                as platform,
        cast(created_at as timestamp)                               as donated_at,
        cast(amount as float64)                                     as gross_amount,
        cast(platform_fee as float64)                               as platform_fee,
        cast(amount as float64) - cast(platform_fee as float64)     as net_amount,
        lower(trim(payment_method))                                 as payment_method,
        cast(is_recurring as bool)                                  as is_recurring,
        lower(trim(campaign_title))                                 as campaign_name,
        donor_email                                                 as donor_email_raw,
        to_hex(md5(lower(trim(donor_email))))                       as donor_id,
        utm_source                                                  as utm_source,
        utm_medium                                                  as utm_medium,
        utm_campaign                                                as utm_campaign,
        utm_content                                                 as utm_content

    from {{ source('raw', 'raw_givebutter_donations') }}
),

zeffy as (
    select
        cast(id as string)                                          as donation_id,
        'zeffy'                                                     as platform,
        cast(date as timestamp)                                     as donated_at,
        cast(total_amount as float64)                               as gross_amount,
        0.0                                                         as platform_fee,
        cast(total_amount as float64)                               as net_amount,
        'card'                                                      as payment_method,
        false                                                       as is_recurring,
        lower(trim(form_name))                                      as campaign_name,
        email                                                       as donor_email_raw,
        to_hex(md5(lower(trim(email))))                             as donor_id,
        null                                                        as utm_source,
        null                                                        as utm_medium,
        null                                                        as utm_campaign,
        null                                                        as utm_content

    from {{ source('raw', 'raw_zeffy_donations') }}
),

unioned as (
    select * from givebutter
    union all
    select * from zeffy
),

final as (
    select
        *,
        date_trunc(donated_at, month)                               as donation_month,
        extract(year from donated_at)                               as donation_year,
        current_timestamp()                                         as _loaded_at
    from unioned
    where gross_amount > 0
)

select * from final
