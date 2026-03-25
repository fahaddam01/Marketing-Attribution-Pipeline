-- date_spine.sql
-- Generates a complete date series between two dates.
-- Used in cohort analysis to fill in months with zero donations.
{% macro generate_date_spine(start_date, end_date, datepart='day') %}
    with date_spine as (
        {{ dbt_utils.date_spine(
            datepart=datepart,
            start_date="cast('" ~ start_date ~ "' as date)",
            end_date="cast('" ~ end_date ~ "' as date)"
        ) }}
    )
    select cast(date_{{ datepart }} as date) as date_{{ datepart }}
    from date_spine
{% endmacro %}
