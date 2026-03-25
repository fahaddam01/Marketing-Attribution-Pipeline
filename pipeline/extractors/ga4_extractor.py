"""
GA4 Data API extractor.
Pulls session, event, and conversion data into BigQuery raw layer.
"""

import os
from datetime import date, timedelta
from google.analytics.data_v1beta import BetaAnalyticsDataClient
from google.analytics.data_v1beta.types import DateRange, Dimension, Metric, RunReportRequest
from google.cloud import bigquery
from ..utils.logger import get_logger

logger = get_logger(__name__)

PROPERTY_ID = os.environ.get("GA4_PROPERTY_ID", "")
BQ_PROJECT  = os.environ.get("BIGQUERY_PROJECT", "")
BQ_DATASET  = os.environ.get("BQ_RAW_DATASET", "raw")

GA4_SESSION_METRICS = [
    "sessions", "engagedSessions", "bounceRate",
    "averageSessionDuration", "conversions", "totalRevenue"
]
GA4_SESSION_DIMENSIONS = [
    "date", "sessionSource", "sessionMedium", "sessionCampaignName",
    "sessionDefaultChannelGroup", "landingPage", "deviceCategory"
]


class GA4Extractor:
    """Extracts GA4 data and loads to BigQuery raw layer."""

    def __init__(self):
        self.client = BetaAnalyticsDataClient()
        self.bq = bigquery.Client(project=BQ_PROJECT)

    def extract_sessions(self, start_date: str, end_date: str) -> int:
        logger.info(f"Extracting GA4 sessions: {start_date} to {end_date}")

        request = RunReportRequest(
            property=f"properties/{PROPERTY_ID}",
            date_ranges=[DateRange(start_date=start_date, end_date=end_date)],
            dimensions=[Dimension(name=d) for d in GA4_SESSION_DIMENSIONS],
            metrics=[Metric(name=m) for m in GA4_SESSION_METRICS],
        )

        response = self.client.run_report(request)
        rows = self._parse_response(response, GA4_SESSION_DIMENSIONS, GA4_SESSION_METRICS)

        table_id = f"{BQ_PROJECT}.{BQ_DATASET}.raw_ga4_sessions"
        return self._load_to_bq(rows, table_id, self._sessions_schema())

    def _parse_response(self, response, dimensions, metrics) -> list:
        rows = []
        for row in response.rows:
            record = {}
            for i, dim in enumerate(dimensions):
                record[dim] = row.dimension_values[i].value
            for i, met in enumerate(metrics):
                record[met] = float(row.metric_values[i].value)
            rows.append(record)
        return rows

    def _load_to_bq(self, rows: list, table_id: str, schema) -> int:
        if not rows:
            logger.warning(f"No rows to load for {table_id}")
            return 0

        job_config = bigquery.LoadJobConfig(
            schema=schema,
            write_disposition=bigquery.WriteDisposition.WRITE_APPEND,
        )

        job = self.bq.load_table_from_json(rows, table_id, job_config=job_config)
        job.result()

        logger.info(f"Loaded {len(rows)} rows into {table_id}")
        return len(rows)

    @staticmethod
    def _sessions_schema():
        return [
            bigquery.SchemaField("date",                       "DATE"),
            bigquery.SchemaField("sessionSource",              "STRING"),
            bigquery.SchemaField("sessionMedium",              "STRING"),
            bigquery.SchemaField("sessionCampaignName",        "STRING"),
            bigquery.SchemaField("sessionDefaultChannelGroup", "STRING"),
            bigquery.SchemaField("landingPage",                "STRING"),
            bigquery.SchemaField("deviceCategory",             "STRING"),
            bigquery.SchemaField("sessions",                   "FLOAT64"),
            bigquery.SchemaField("engagedSessions",            "FLOAT64"),
            bigquery.SchemaField("bounceRate",                 "FLOAT64"),
            bigquery.SchemaField("averageSessionDuration",     "FLOAT64"),
            bigquery.SchemaField("conversions",                "FLOAT64"),
            bigquery.SchemaField("totalRevenue",               "FLOAT64"),
        ]
