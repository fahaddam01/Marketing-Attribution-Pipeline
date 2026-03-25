# Attribution Methodology

## Why attribution matters

A single donor typically touches multiple channels before converting.
If we credit only the last click (the default in most GA4 setups), we dramatically undervalue email nurture and social awareness campaigns, and overvalue branded search.

This pipeline computes three models in parallel so stakeholders can compare:

## Models

### First-touch
Full credit to the first session that can be linked to the donation. 
- Best for: understanding acquisition channel effectiveness
- Biases toward: top-of-funnel channels (social, display)

### Last-touch
Full credit to the final session before conversion.
- Best for: identifying conversion-driving channels
- Biases toward: email, direct, branded search

### Linear
Equal credit split across all touchpoints in the conversion window.
- Best for: understanding the full journey contribution
- More conservative than first/last; preferred for budget allocation

## Conversion window

Default: 30 days. Configurable via `vars.attribution_window_days` in `dbt_project.yml`.

A session is included in a donation's attribution chain if it occurred within the window **and** its `campaign_name` matches the donation's `utm_campaign`.

## Limitations

- Sessions without UTM parameters cannot be attributed (appear as "direct/none")
- Cross-device journeys are not captured (GA4 client_id is device-scoped)
- Offline donations (checks, wire transfers) have no session attribution

## Recommended model for budget decisions

Linear attribution. It avoids the winner-take-all distortion of first/last-touch and better reflects the contribution of each channel to the final conversion.
