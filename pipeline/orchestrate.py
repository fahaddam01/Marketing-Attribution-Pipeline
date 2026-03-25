"""
Pipeline orchestrator.

Usage:
    python orchestrate.py --source all
    python orchestrate.py --source ga4 --start 2024-01-01 --end 2024-01-31
"""

import argparse
import sys
from datetime import date, timedelta
from utils.logger import get_logger

logger = get_logger("orchestrator")


def parse_args():
    p = argparse.ArgumentParser()
    p.add_argument("--source", choices=["all", "ga4", "email", "donations"], default="all")
    p.add_argument("--date",  help="Single date YYYY-MM-DD. Defaults to yesterday.")
    p.add_argument("--start", help="Start date for range")
    p.add_argument("--end",   help="End date for range")
    return p.parse_args()


def resolve_dates(args):
    if args.start and args.end:
        return args.start, args.end
    if args.date:
        return args.date, args.date
    yesterday = (date.today() - timedelta(days=1)).isoformat()
    return yesterday, yesterday


def run(args):
    start, end = resolve_dates(args)
    logger.info(f"Pipeline start | sources={args.source} | {start} to {end}")

    results = {}

    if args.source in ("all", "ga4"):
        from extractors.ga4_extractor import GA4Extractor
        ex = GA4Extractor()
        results["ga4_sessions"] = ex.extract_sessions(start, end)

    if args.source in ("all", "email"):
        logger.info("Email extractor: would pull Mailchimp campaign activity")
        results["email_events"] = 0

    if args.source in ("all", "donations"):
        logger.info("Donation extractor: would pull Givebutter/Zeffy transactions")
        results["donations"] = 0

    for key, count in results.items():
        logger.info(f"  {key}: {count:,} rows loaded")

    return 0


if __name__ == "__main__":
    sys.exit(run(parse_args()))
