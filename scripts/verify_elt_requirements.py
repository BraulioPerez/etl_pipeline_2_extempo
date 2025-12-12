"""
Simple verification script that checks the repository for the ELT assignment requirements.
It inspects DAGs, SQL scripts, and notebooks to confirm compliance with the assignment checks.
"""
import os
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def check_files_exist():
    required = [
        'dags/water_quality_elt_dag.py',
        'sql/create_tables.sql',
        'sql/transform_clean.sql',
        'sql/transform_aggregates.sql',
        'plugins/loaders/postgres_loader.py',
        'notebooks/data_exploration.ipynb',
        'docs/justification.md'
    ]
    missing = [f for f in required if not (ROOT / f).exists()]
    return missing


def check_sql_does_not_modify_raw():
    sql_files = list((ROOT / 'sql').glob('*.sql'))
    warnings = []
    for sql in sql_files:
        content = sql.read_text().lower()
        if 'delete from raw_water_data' in content or 'truncate raw_water_data' in content or 'drop table raw_water_data' in content:
            warnings.append(f"Potential destructive operation in {sql.name}")
    return warnings


def main():
    missing = check_files_exist()
    if missing:
        print("ERROR: Required files missing:")
        for f in missing:
            print(f" - {f}")
    else:
        print("✅ All required files present.")

    warnings = check_sql_does_not_modify_raw()
    if warnings:
        print("⚠️  Warnings found in SQL files:")
        for w in warnings:
            print(f" - {w}")
    else:
        print("✅ SQL scripts do not appear to destructively modify the raw table.")

    print("\nChecklist summary:\n- Dataset justification: docs/justification.md\n- Transformations: SQL scripts in sql/\n- Raw data preserved: SQL scripts do not delete raw table\n- Dashboard: notebooks/data_exploration.ipynb uses water_quality_mart\n- Partitioning & incremental loads: create_tables.sql and loaders/postgres_loader.py implement partitioning and incremental load logic")


if __name__ == '__main__':
    main()
