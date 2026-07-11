"""
Calendar Dimension Generator (`src.generators.generate_calendar`)

Generates a 365-day enterprise calendar dimension table covering calendar year 2025.
Includes temporal flags such as weekend, national holidays, Ramadan, Eid al-Fitr,
Christmas, and New Year to support dimensional querying in BigQuery and Looker Studio.
"""

import os
from datetime import date, timedelta
import pandas as pd


# Indonesian / Regional Public Holidays & Seasonal Periods for Calendar Year 2025
PUBLIC_HOLIDAYS_2025 = {
    "2025-01-01": "New Year's Day",
    "2025-01-29": "Chinese New Year",
    "2025-03-29": "Nyepi (Bali Hindu New Year)",
    "2025-03-31": "Eid al-Fitr (Hari Raya Idul Fitri) Day 1",
    "2025-04-01": "Eid al-Fitr (Hari Raya Idul Fitri) Day 2",
    "2025-04-18": "Good Friday",
    "2025-05-01": "International Labor Day",
    "2025-05-12": "Vesak Day",
    "2025-05-29": "Ascension Day of Jesus Christ",
    "2025-06-01": "Pancasila Day",
    "2025-06-07": "Eid al-Adha (Hari Raya Idul Adha)",
    "2025-06-27": "Islamic New Year",
    "2025-08-17": "Indonesian Independence Day",
    "2025-09-05": "Prophet Muhammad's Birthday",
    "2025-12-25": "Christmas Day",
}

# Ramadan Fasting Month Period for 2025 (Approximate: March 1 - March 30)
RAMADAN_START_2025 = date(2025, 3, 1)
RAMADAN_END_2025 = date(2025, 3, 30)


def generate_calendar_data(start_date_str: str = "2025-01-01", num_days: int = 365) -> pd.DataFrame:
    """
    Generates a DataFrame containing daily calendar dimension attributes for `num_days`.

    Args:
        start_date_str (str): ISO formatted start date (YYYY-MM-DD).
        num_days (int): Number of consecutive days to generate.

    Returns:
        pd.DataFrame: Structured calendar dimension dataset.
    """
    start_dt = date.fromisoformat(start_date_str)
    records = []

    for i in range(num_days):
        curr_dt = start_dt + timedelta(days=i)
        dt_str = curr_dt.isoformat()
        date_key = int(curr_dt.strftime("%Y%m%d"))
        day_of_week = curr_dt.weekday() + 1  # 1 = Monday, 7 = Sunday
        day_name = curr_dt.strftime("%A")
        is_weekend = day_of_week in [6, 7]

        # Holiday & Season checks
        holiday_name = PUBLIC_HOLIDAYS_2025.get(dt_str, None)
        is_national_holiday = holiday_name is not None
        is_ramadan = RAMADAN_START_2025 <= curr_dt <= RAMADAN_END_2025
        is_christmas = dt_str == "2025-12-25"
        is_new_year = dt_str in ["2025-01-01", "2025-12-31"]

        records.append({
            "date": dt_str,
            "date_key": date_key,
            "weekday": day_of_week,
            "day_name": day_name,
            "weekend": is_weekend,
            "holiday": is_national_holiday,
            "ramadan": is_ramadan,
            "christmas": is_christmas,
            "new_year": is_new_year,
            "national_holiday": holiday_name if holiday_name else "None",
        })

    df_calendar = pd.DataFrame(records)
    return df_calendar


def main():
    """
    Main execution routine for generating and exporting the calendar dimension CSV.
    """
    print("Initializing Calendar dimension generation...")
    df_calendar = generate_calendar_data(start_date_str="2025-01-01", num_days=365)

    # Output directory handling
    output_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "data", "raw"))
    os.makedirs(output_dir, exist_ok=True)
    output_path = os.path.join(output_dir, "calendar.csv")

    df_calendar.to_csv(output_path, index=False)
    print(f"Successfully generated {len(df_calendar)} calendar records -> {output_path}")


if __name__ == "__main__":
    main()
