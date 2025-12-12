# Demo & Presentation Guide

This file helps you prepare a short 5–7 minute demo of the ELT pipeline.

1. Start Airflow UI and Scheduler (if using Docker Compose):

```bash
docker-compose up -d
```

2. Trigger or wait for the DAG to run (`water_quality_elt_pipeline`). Show in the Airflow UI:
- Graph View (to show tasks)
- Tree View (to show executions and retries)

3. Demonstrate raw data is unmodified:
- Connect to Postgres and run: `SELECT * FROM raw_water_data LIMIT 10;`

4. Show analytics (transformed) table: `SELECT * FROM water_quality_mart ORDER BY date DESC LIMIT 10;`

5. Open `notebooks/data_exploration.ipynb` and show the dashboard charts & KPIs (this notebook reads `water_quality_mart` only).

6. Explain why ELT is ideal: raw data is preserved, transformations are push-down SQL, and the analytics mart is versioned and exported to Parquet for BI tools.

7. Optionally, show logs and `pipeline_execution_log` table to convey error-handling and monitoring: `SELECT * FROM pipeline_execution_log ORDER BY execution_date DESC LIMIT 20;`
