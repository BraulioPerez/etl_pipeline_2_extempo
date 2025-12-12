# Water Quality ELT Pipeline

<div align="center">

![Version](https://img.shields.io/badge/version-1.0.0-blue)
![Python](https://img.shields.io/badge/python-3.11-blue)
![Airflow](https://img.shields.io/badge/airflow-2.7.3-orange)
![PostgreSQL](https://img.shields.io/badge/postgresql-15-blue)
![License](https://img.shields.io/badge/license-MIT-green)

**Pipeline completo de Extract–Load–Transform para el monitoreo continuo de calidad del agua en cuencas hidrográficas**

</div>

---

## Tabla de Contenidos

- [Descripción General](#descripción-general)
- [Contexto Socioambiental](#contexto-socioambiental)
- [Arquitectura del Sistema](#arquitectura-del-sistema)
 - [Dataset Justification](#dataset-justification)
- [Instalación](#instalación)
- [Uso](#uso)
 - [Demo Instructions](#demo--presentation-guide)
- [Pipeline ELT](#pipeline-elt)
- [Estructura del Proyecto](#estructura-del-proyecto)
- [Análisis y Monitoreo](#análisis-y-monitoreo)
- [Futuras Mejoras](#futuras-mejoras)
- [Troubleshooting](#troubleshooting)
- [Licencia](#licencia)
- [Contribuciones](#contribuciones)
- [Contacto](#contacto)

---

## Descripción General

Este proyecto implementa un **pipeline ELT integral** para el monitoreo de la calidad del agua a partir de datos simulados provenientes de sensores IoT. La solución emplea Apache Airflow para la orquestación, PostgreSQL para almacenamiento analítico y Python para el procesamiento de datos.

### Tecnologías Principales

- Apache Airflow 2.7.3
- PostgreSQL 15
- Docker & Docker Compose
- Python 3.11
- Pandas, NumPy
- Faker para datos sintéticos

---

## Contexto Socioambiental

El acceso a agua limpia es un requisito esencial para el desarrollo social y económico. En América Latina:

- Más del 70% de los cuerpos de agua presentan algún nivel de contaminación.
- La falta de monitoreo continuo dificulta la detección temprana de riesgos.
- Las decisiones de gestión suelen basarse en información desactualizada.

Este proyecto simula una red de **50 estaciones de monitoreo** distribuidas en cinco cuencas principales de México:

- Río Bravo  
- Río Pánuco  
- Río Grijalva  
- Río Usumacinta  
- Río Lerma  

Cada estación genera mediciones horarias de parámetros físico–químicos clave.

## Dataset Justification

See `docs/justification.md` for a short justification including social/environmental impact, beneficiaries, and why ELT is the correct architecture for this dataset.

---

## Arquitectura del Sistema

- `sql/` contains table creation and transformation scripts (`transform_clean.sql`, `transform_aggregates.sql`) executed in the data warehouse (push-down SQL).
- The `raw_water_data` table is partitioned by `timestamp` for scalability; the pipeline uses incremental loads and writes results to `clean_water_data`, `daily_water_stats` and `water_quality_mart`.
- The `notebooks/data_exploration.ipynb` file demonstrates a dashboard built using only the `water_quality_mart` analytics layer (no raw data used).

## Demo & Presentation

Follow `docs/demo_instructions.md` for a short 5–7 minute demo checklist showing the DAG, raw table (unmodified), analytics table (transformed), and the notebook dashboard (using transformed data only).

