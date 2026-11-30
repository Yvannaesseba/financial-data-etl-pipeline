# Financial Data ETL Pipeline: Google Drive to PostgreSQL

## Project Overview

This project was completed as part of my Amdari Data & Cloud Engineering internship.

The task was to build an ETL pipeline for Sablewave Financial, a fictional South African bank. The pipeline automates the extraction of CSV files from Google Drive, cleans the data using Python and pandas, and loads it into PostgreSQL for reporting and analysis.

```
Google Drive (CSV files) → Python extract → pandas transform → PostgreSQL (staging schema)
```

## My Contribution

The five Python modules were provided in the instructor's guide, and I used them as given. My own work was exploring the three datasets in a notebook before building the pipeline, setting up and running it on macOS (the guide was written for Ubuntu), checking the loaded data with SQL queries, and writing this documentation.

## Data Sources

Three datasets were provided:

| Dataset          | Records | Description                      |
| ---------------- | ------: | -------------------------------- |
| customers.csv    |     152 | Customer details and segments    |
| accounts.csv     |     221 | Account information and balances |
| transactions.csv |   2,025 | Financial transactions           |

The datasets are linked through customer and account IDs. Accounts are linked to customers, while transactions are linked to accounts.

## Tools and Project Structure

**Technologies:** Python, pandas, Google Drive API, PostgreSQL, SQLAlchemy and psycopg2.

```
├── src/
│   ├── config.py        loads settings from .env
│   ├── extract.py       downloads files from Google Drive
│   ├── transform.py     cleans and transforms the data
│   ├── load.py          loads the data into PostgreSQL
│   └── main.py          runs the pipeline
├── notebooks/eda.ipynb  data exploration before building the pipeline
├── sql/verification_queries.sql  checks run on the loaded data
└── requirements.txt
```

## ETL Process

The pipeline downloads the three CSV files using the Google Drive API and a service account with read-only access.

The transformation applies the following rules:

| Problem                                  | Where                  | Rule applied                                                                                                             |
| ---------------------------------------- | ---------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| Inconsistent column names                | All files              | Converted to lower-case snake_case, e.g. `Customer ID` → `customer_id`                                              |
| Completely empty rows                    | All files              | Removed                                                                                                                  |
| Exact duplicate rows                     | All files              | Removed                                                                                                                  |
| Leading or trailing spaces               | All files              | Trimmed from text columns                                                                                                |
| Mixed casing                             | All files              | Names, account status, descriptions and channels converted to title case; emails to lower case                           |
| Invalid dates (e.g. 31/02/2026)          | All files              | Converted to NULL; transactions with no valid date are removed                                                           |
| Invalid or missing numbers               | Accounts, transactions | Converted to NULL; transactions with no valid amount are removed                                                         |
| Deposits or refunds recorded as negative | Transactions           | Converted to positive                                                                                                    |
| Money in and money out not distinguished | Transactions           | New `signed_amount` column: purchases, withdrawals, transfers and fees are negative; deposits and refunds are positive |
| No audit trail                           | All files              | `source_file` and `loaded_at` columns added to every row                                                             |

The processed data is loaded into PostgreSQL under the `staging` schema. Records previously loaded from the same source file are deleted before reloading to prevent duplicates from accumulating.

## Setup and Execution

The project requires Python, PostgreSQL and a Google Cloud service account with access to the source files.

1. Create a virtual environment and install the dependencies:

```bash
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

2. Create a PostgreSQL user and database:

```sql
CREATE USER pipeline_user WITH PASSWORD 'your_password';
CREATE DATABASE finance_db OWNER pipeline_user;
```

3. Enable the Google Drive API, save the service account key in `credentials/credentials_service_account.json`, and share the source folder with the service account.
4. Create a `.env` file containing `DRIVE_FOLDER_ID`, `SERVICE_ACCOUNT_FILE`, `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER` and `DB_PASSWORD`.
5. Run the pipeline:

```bash
python src/main.py
```

The `.env` file and service account credentials should not be committed to GitHub.

## Results and Verification

| Dataset      | Original rows | Loaded rows |
| ------------ | ------------: | ----------: |
| Customers    |           152 |         150 |
| Accounts     |           221 |         220 |
| Transactions |         2,025 |       1,930 |

The pipeline removed 2 duplicate customer records and 1 duplicate account record. For transactions, 25 duplicate records were removed, followed by 70 records with missing or invalid dates or amounts.

I checked the loaded data with SQL queries in PostgreSQL (see `sql/verification_queries.sql`):

| Check                                           | Result       |
| ----------------------------------------------- | ------------ |
| Duplicate customer, account and transaction IDs | [add result] |
| Missing identifiers                             | [add result] |
| Transactions with no matching account           | [add result] |
| Accounts with no matching customer              | [add result] |

I also ran analytical queries, including net amounts by category and joins across all three tables.

The pipeline was executed a second time with unchanged source files. All three row counts remained the same, while the `loaded_at` timestamps changed, confirming that the rerun replaced the previous records rather than duplicating them.

## Limitations and Improvements

The current pipeline runs manually and processes all source files again on each execution.

Possible improvements include incremental loading, automated scheduling, additional data validation and better handling of failures during loading.
