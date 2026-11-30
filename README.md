# Financial Data ETL Pipeline: Google Drive to PostgreSQL

## Project Overview

This project was completed as part of my Amdari Data & Cloud Engineering internship.

The task was to build an ETL pipeline for Sablewave Financial, a fictional South African bank. The pipeline automates the extraction of CSV files from Google Drive, cleans the data using Python and pandas, and loads it into PostgreSQL for reporting and analysis.

```text
Google Drive (CSV files) → Python extraction → pandas transformation → PostgreSQL (staging schema)
```

## Data Sources

Three datasets were provided:

| Dataset | Original records | Description |
|---|---:|---|
| customers.csv | 152 | Customer details and segments |
| accounts.csv | 221 | Account information and balances |
| transactions.csv | 2,025 | Financial transactions |

The datasets are related through customer and account IDs. Each account belongs to a customer, and each transaction is associated with an account.

## Technologies and Project Structure

**Technologies:** Python, pandas, Jupyter Notebook, Google Drive API, PostgreSQL, SQLAlchemy, psycopg2, SQL and Git.

```text
gdrive_to_postgres/
├── src/
│   ├── config.py
│   ├── extract.py
│   ├── transform.py
│   ├── load.py
│   └── main.py
├── eda.ipynb
├── verification_queries.sql
├── requirements.txt
├── .gitignore
└── README.md
```

The `src` folder contains the ETL modules. The EDA notebook contains my initial exploration of the source data, while the SQL file contains queries used to examine and verify the data loaded into PostgreSQL.

## Exploratory Data Analysis

Before running the pipeline, I explored the three CSV files using pandas in a Jupyter notebook.

The exploration included:

- Checking the number of rows, columns and data types.
- Identifying missing values and duplicate records.
- Examining transaction amounts and categorical values.
- Checking relationships between customers, accounts and transactions.

This helped me understand the structure and quality of the source data and the reasons behind some of the cleaning rules used in the pipeline.

The notebook is available in [`eda.ipynb`](eda.ipynb).

## ETL Process

### Extraction

The pipeline connects to Google Drive using a service account with read-only access and downloads the three CSV files.

### Transformation

The transformation stage applies the following cleaning rules:

| Problem | Rule applied |
|---|---|
| Inconsistent column names | Converted to lowercase snake_case |
| Completely empty rows | Removed |
| Exact duplicate rows | Removed |
| Leading and trailing spaces | Trimmed from text columns |
| Inconsistent text casing | Standardised names, statuses, descriptions, channels and email addresses |
| Invalid dates | Converted to NULL; transactions without valid dates removed |
| Invalid or missing numbers | Converted to NULL; transactions without valid amounts removed |
| Negative deposits or refunds | Converted to positive values |
| Money in and money out | Added `signed_amount` to distinguish incoming and outgoing transactions |
| Missing load metadata | Added `source_file` and `loaded_at` columns |

### Loading

The cleaned data is loaded into the `staging` schema in PostgreSQL.

Before loading records from a source file, the pipeline deletes previously loaded records associated with that file. This prevents duplicate records from accumulating during successful repeat executions.

## Setup and Execution

The project requires Python, PostgreSQL and a Google Cloud service account with access to the source files.

**1. Create a virtual environment and install dependencies**

```bash
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

**2. Create the PostgreSQL user and database**

Run the following SQL using a PostgreSQL account with sufficient permissions:

```sql
CREATE USER pipeline_user WITH PASSWORD 'your_password';
CREATE DATABASE finance_db OWNER pipeline_user;
```

**3. Configure Google Drive access**

Enable the Google Drive API, save the service account key as `credentials/credentials_service_account.json`, and share the source folder with the service account.

**4. Set environment variables**

Create a `.env` file containing:

```text
DRIVE_FOLDER_ID=
SERVICE_ACCOUNT_FILE=
DB_HOST=
DB_PORT=
DB_NAME=
DB_USER=
DB_PASSWORD=
```

The `.env` file and service account credentials are excluded from version control and should never be committed to GitHub.

**5. Run the pipeline**

```bash
python src/main.py
```

## Results

After cleaning and loading, the following records were stored in PostgreSQL:

| Dataset | Original rows | Loaded rows |
|---|---:|---:|
| Customers | 152 | 150 |
| Accounts | 221 | 220 |
| Transactions | 2,025 | 1,930 |

The pipeline removed 2 duplicate customer records and 1 duplicate account record.

For transactions, 25 duplicate records were removed, followed by 70 records with missing or invalid dates or amounts.

## SQL Verification and Analysis

After running the pipeline, I used PostgreSQL queries to check the loaded tables and explore the data.

These included:

- Checking the final record counts in all three staging tables.
- Calculating transaction counts and net amounts by category.
- Joining transactions, accounts and customers to analyse transactions by customer segment.

The queries are available in [`verification_queries.sql`](verification_queries.sql).

### Repeat Execution Test

I executed the pipeline a second time using the same source files.

The record counts remained unchanged:

- Customers: 150
- Accounts: 220
- Transactions: 1,930

The `loaded_at` timestamps changed, showing that records were reloaded without increasing the total row counts.

This demonstrates that the pipeline can be rerun successfully with unchanged input files without accumulating duplicates.

## Limitations and Future Improvements

The current pipeline runs manually and processes the source files again on every execution.

Possible improvements include:

- Incremental loading to process only new or changed data.
- Automated scheduling.
- Additional data-quality checks.
- Improved transaction handling to make database loading safer if a failure occurs.

These improvements would make the pipeline more efficient and reliable for larger datasets.