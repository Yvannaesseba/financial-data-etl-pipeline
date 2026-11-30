-- RandFlow verification queries


-- Check the database connection
SELECT current_database(), current_user;


-- Check the staging tables exist
SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema = 'staging'
ORDER BY table_name;


-- Check column names and data types
SELECT table_name, column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'staging'
ORDER BY table_name, ordinal_position;


-- Record counts
SELECT 'customers' AS table_name, COUNT(*) AS total FROM staging.customers
UNION ALL
SELECT 'accounts', COUNT(*) FROM staging.accounts
UNION ALL
SELECT 'transactions', COUNT(*) FROM staging.transactions;


-- Preview the loaded data
SELECT * FROM staging.customers LIMIT 10;
SELECT * FROM staging.accounts LIMIT 10;
SELECT * FROM staging.transactions LIMIT 10;


-- Duplicate identifiers
SELECT customer_id, COUNT(*)
FROM staging.customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

SELECT account_id, COUNT(*)
FROM staging.accounts
GROUP BY account_id
HAVING COUNT(*) > 1;

SELECT transaction_id, COUNT(*)
FROM staging.transactions
GROUP BY transaction_id
HAVING COUNT(*) > 1;


-- Missing identifiers
SELECT 'customers' AS table_name, COUNT(*) AS missing_ids
FROM staging.customers WHERE customer_id IS NULL
UNION ALL
SELECT 'accounts', COUNT(*)
FROM staging.accounts WHERE account_id IS NULL
UNION ALL
SELECT 'transactions', COUNT(*)
FROM staging.transactions WHERE transaction_id IS NULL;


-- Transactions with no matching account
SELECT COUNT(*) AS unmatched_transactions
FROM staging.transactions t
LEFT JOIN staging.accounts a ON t.account_id = a.account_id
WHERE a.account_id IS NULL;


-- Accounts with no matching customer
SELECT COUNT(*) AS unmatched_accounts
FROM staging.accounts a
LEFT JOIN staging.customers c ON a.customer_id = c.customer_id
WHERE c.customer_id IS NULL;


-- Check the transformed and audit columns
SELECT transaction_id, signed_amount, source_file, loaded_at
FROM staging.transactions
LIMIT 10;


-- Source file and load time
SELECT 'customers' AS table_name, source_file, COUNT(*) AS total_records,
       MIN(loaded_at) AS earliest_load, MAX(loaded_at) AS latest_load
FROM staging.customers GROUP BY source_file
UNION ALL
SELECT 'accounts', source_file, COUNT(*), MIN(loaded_at), MAX(loaded_at)
FROM staging.accounts GROUP BY source_file
UNION ALL
SELECT 'transactions', source_file, COUNT(*), MIN(loaded_at), MAX(loaded_at)
FROM staging.transactions GROUP BY source_file;


-- Net amount by category
SELECT category,
       COUNT(*) AS total_transactions,
       ROUND(SUM(signed_amount)::numeric, 2) AS net_amount
FROM staging.transactions
GROUP BY category
ORDER BY total_transactions DESC;


-- Join all three tables
SELECT c.customer_id, a.account_id, t.transaction_id, t.signed_amount
FROM staging.transactions t
INNER JOIN staging.accounts a ON t.account_id = a.account_id
INNER JOIN staging.customers c ON a.customer_id = c.customer_id
LIMIT 10;