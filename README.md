<div align="center">

# 📊 Marketing Attribution Pipeline
### End-to-End Analytics Engineering · dbt · BigQuery · Python · Looker Studio

![Python](https://img.shields.io/badge/Python-3.11-3776AB?style=flat-square&logo=python&logoColor=white)
![dbt](https://img.shields.io/badge/dbt-1.7-FF694B?style=flat-square&logo=dbt&logoColor=white)
![BigQuery](https://img.shields.io/badge/BigQuery-Google-4285F4?style=flat-square&logo=googlecloud&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-PostgreSQL%20Compatible-336791?style=flat-square&logo=postgresql&logoColor=white)

A production-grade marketing analytics pipeline that ingests raw campaign data from multiple sources, transforms it through a dimensional model, and surfaces donor/customer attribution insights via a live dashboard.

**Built to answer:** *Which channels drive the highest-value donors? What does the conversion funnel look like by cohort? Where should the next $10K in campaign spend go?*

</div>

---

## 🗺️ Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         DATA SOURCES                            │
│  GA4 Events  │  Email (Mailchimp API)  │  CRM (HubSpot)        │
│  Givebutter  │  UTM Parameters         │  Authorize.net         │
└──────────────────────────┬──────────────────────────────────────┘
                           │  Python ingestion layer
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                      RAW LAYER (BigQuery)                       │
│  raw_ga4_events  │  raw_email_events  │  raw_donations          │
│  raw_utm_sessions │  raw_crm_contacts │  raw_transactions       │
└──────────────────────────┬──────────────────────────────────────┘
                           │  dbt staging models
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                    STAGING LAYER (dbt)                          │
│  stg_sessions    │  stg_email_events  │  stg_donations          │
│  stg_contacts    │  stg_transactions  │  stg_campaigns          │
└──────────────────────────┬──────────────────────────────────────┘
                           │  dbt intermediate models
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                  INTERMEDIATE LAYER (dbt)                       │
│  int_session_attribution  │  int_donor_journey                  │
│  int_campaign_touchpoints │  int_channel_performance            │
└──────────────────────────┬──────────────────────────────────────┘
                           │  dbt mart models
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                      MART LAYER (dbt)                           │
│  fct_donations           │  dim_donors    │  dim_campaigns      │
│  fct_email_engagement    │  dim_channels  │  dim_dates          │
│  mart_attribution        │  mart_cohorts  │  mart_campaign_roi  │
└──────────────────────────┬──────────────────────────────────────┘
                           │
                           ▼
                   📊 Looker Studio Dashboard
```

---

## 📁 Project Structure

```
marketing-attribution-pipeline/
├── pipeline/                    # Python ingestion layer
│   ├── extractors/
│   │   ├── ga4_extractor.py     # GA4 Data API → BigQuery raw
│   │   ├── email_extractor.py   # Mailchimp API → BigQuery raw
│   │   ├── crm_extractor.py     # HubSpot API → BigQuery raw
│   │   └── donation_extractor.py
│   ├── loaders/
│   │   └── bigquery_loader.py   # Unified BQ loader w/ schema validation
│   ├── utils/
│   │   ├── schema_validator.py
│   │   └── logger.py
│   └── orchestrate.py           # Main pipeline entry point
├── dbt_project/
│   ├── models/
│   │   ├── staging/             # 1:1 source cleaning, no business logic
│   │   ├── intermediate/        # Session attribution, journey assembly
│   │   └── marts/               # fct_, dim_, mart_ tables for BI
│   ├── seeds/                   # UTM campaign taxonomy, channel mapping
│   ├── tests/                   # Custom dbt tests (not_null, referential integrity)
│   └── macros/                  # Reusable SQL macros (date_spine, safe_divide)
├── dashboard/
│   └── looker_spec.md           # Dashboard field map and KPI definitions
├── data/
│   └── sample/                  # Anonymized sample data for local testing
└── docs/
    ├── data_dictionary.md
    └── attribution_methodology.md
```

---

## 🔑 Key Models

### `mart_attribution` — the core output table

| Column | Type | Description |
|---|---|---|
| `donation_id` | STRING | Unique donation identifier |
| `donor_id` | STRING | Hashed donor identifier |
| `attributed_channel` | STRING | First-touch / last-touch / linear |
| `attributed_campaign` | STRING | Campaign that drove conversion |
| `conversion_window_days` | INT64 | Days from first touch to donation |
| `donation_amount` | FLOAT64 | Gross donation amount |
| `platform_fee` | FLOAT64 | Processor fee (Givebutter/Zeffy) |
| `net_donation` | FLOAT64 | `donation_amount - platform_fee` |
| `is_recurring` | BOOL | Recurring gift flag |
| `cohort_month` | DATE | Donor acquisition cohort |
| `donor_lifetime_value` | FLOAT64 | Cumulative donor LTV |

### `mart_cohorts` — retention & LTV by acquisition cohort

Tracks what % of donors acquired in month M return in month M+1, M+3, M+6, M+12. Powers the cohort retention grid in the dashboard.

### `mart_campaign_roi` — channel efficiency

```sql
-- Sample: cost-per-donation by channel
SELECT
    channel,
    campaign_name,
    SUM(spend)                                    AS total_spend,
    COUNT(DISTINCT donation_id)                   AS conversions,
    SUM(net_donation)                             AS total_revenue,
    SAFE_DIVIDE(SUM(spend), COUNT(DISTINCT donation_id)) AS cost_per_donor,
    SAFE_DIVIDE(SUM(net_donation), SUM(spend))    AS roas
FROM mart_campaign_roi
GROUP BY 1, 2
ORDER BY roas DESC
```

---

## 📊 Dashboard KPIs

| KPI | Formula | Target |
|---|---|---|
| Conversion Rate | `donations / sessions` | > 2.5% |
| Cost Per Donor | `total_spend / new_donors` | < $45 |
| Donor Retention (M+1) | `returning_donors / cohort_size` | > 35% |
| Email → Donation Rate | `donations_from_email / email_clicks` | > 4% |
| ROAS | `net_donations / campaign_spend` | > 8x |
| LTV : CAC Ratio | `avg_ltv / avg_cac` | > 3:1 |

---

## ⚙️ Setup & Quickstart

```bash
# Clone and install
git clone https://github.com/fahaddam01/marketing-attribution-pipeline
cd marketing-attribution-pipeline
pip install -r requirements.txt

# Configure environment
cp .env.example .env
# Add: BIGQUERY_PROJECT, GA4_PROPERTY_ID, MAILCHIMP_API_KEY, HUBSPOT_TOKEN

# Run ingestion pipeline
python pipeline/orchestrate.py --source all --date 2024-01-01

# Run dbt transforms
cd dbt_project
dbt deps
dbt seed
dbt run --select staging
dbt run --select marts
dbt test

# Generate docs
dbt docs generate && dbt docs serve
```

---

## 🧪 Testing Strategy

- **Schema tests**: `not_null`, `unique`, `accepted_values` on all primary keys and categorical fields
- **Custom tests**: referential integrity between `fct_donations` and `dim_donors`, no orphan sessions
- **Data freshness**: dbt source freshness checks (alert if GA4 data > 6 hours stale)
- **Reconciliation**: Python script to cross-validate donation totals against source platform exports

---

## 💡 Design Decisions

**Why dbt over raw SQL scripts?**  
Modularity and testability. Each layer has a single responsibility — staging cleans, intermediates join, marts aggregate. When a source schema changes, only the staging model needs updating.

**Attribution model choice**  
Three models are computed in parallel: first-touch, last-touch, and linear. The dashboard surfaces all three with toggle so stakeholders can compare without re-running queries.

**Why BigQuery over Postgres for this use case?**  
Partitioned tables on `event_date` cut query costs by ~80% on dashboard loads. The GA4 export schema is native to BigQuery. For local dev, dbt profiles.yml points to DuckDB.

---

## 📈 Sample Findings (on anonymized test data)

- Email drives **3.2x higher donor LTV** vs social, but only 18% of volume
- 68% of first-time donors acquired via social never donate again (M+1 retention: 12%)
- Donors who open ≥3 emails before donating have **2.1x higher average gift**
- Last-touch attribution overvalues email by ~40% vs linear model

---

## 🛠 Stack

| Layer | Tool | Why |
|---|---|---|
| Ingestion | Python 3.11, `requests`, `google-cloud-bigquery` | Flexible, version-controlled |
| Transformation | dbt Core 1.7 | Modularity, testing, lineage |
| Warehouse | BigQuery (dev: DuckDB) | Scale, GA4 native, partitioning |
| Orchestration | GitHub Actions (cron) | Zero infrastructure |
| Visualization | Looker Studio | Free, BigQuery native |
| CI/CD | GitHub Actions | dbt test on every PR |

---

<div align="center">
Built by <a href="https://linkedin.com/in/fahadmamjad">Fahad Amjad</a> · MS Business Analytics, DePaul University
</div>
