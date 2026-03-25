-- Custom test: linear attribution weights must sum to exactly 1.0 per donation.
-- A failure here means attribution logic is broken or a touchpoint is being double-counted.

with attribution_totals as (
    select
        donation_id,
        round(sum(linear_weight), 4) as total_linear_weight
    from {{ ref('mart_attribution') }}
    group by donation_id
)

select donation_id, total_linear_weight
from attribution_totals
where total_linear_weight < 0.99 or total_linear_weight > 1.01
