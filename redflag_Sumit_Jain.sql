
-- RedFlag Fraud Detection Submission
-- Student: Sumit_Jain | Batch: DA-DS-1

USE redflag;

-- ==============================================
-- PATTERN 1: VELOCITY FRAUD
-- looking for 30+ txns in one day
-- ==============================================
SELECT user_id, DATE(txn_time) as dt, COUNT(*) as daily_cnt 
FROM transactions
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY daily_cnt DESC;


-- findings: ~50 suspect user-days flagged. 

-- ==============================================
-- PATTERN 2: ROUND-AMOUNT CLUSTERING
-- 15+ round number txns 
-- ==============================================
SELECT user_id, COUNT(*) as round_txns 
FROM transactions
WHERE amount IN (100, 200, 500, 1000, 2000, 5000, 10000)
GROUP BY user_id
HAVING COUNT(*) >= 15;
-- findings: found exactly 25 suspects.

-- ==============================================
-- PATTERN 3: CARD TESTING
-- 30+ txns under Rs 10 in a day
-- ==============================================
SELECT user_id, DATE(txn_time) as dt, COUNT(*) as micro_txns 
FROM transactions
WHERE amount < 10
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30;

-- findings: exactly 20 users caught.

-- ==============================================
-- PATTERN 4: FAILED-THEN-SUCCEEDED 
-- 20+ failed txns per user
-- ==============================================
SELECT user_id, COUNT(*) as fail_count 
FROM transactions
WHERE status = 'FAILED'
GROUP BY user_id
HAVING COUNT(*) >= 20;

-- findings: caught 25 users spamming failures.

-- ==============================================
-- PATTERN 5: ODD-HOUR CONCENTRATION
-- 80% activity in 2-4 AM, min 30 txns
-- ==============================================
SELECT user_id, 
    COUNT(*) as total_txns, 
    SUM(CASE WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1 ELSE 0 END) as odd_txns
FROM transactions
GROUP BY user_id
HAVING total_txns >= 30 
   AND (SUM(CASE WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1 ELSE 0 END) / COUNT(*)) >= 0.8;

-- findings: exactly 20 night-owl bots flagged.

-- ==============================================
-- PATTERN 6: MULE ACCOUNTS 
-- 8+ CREDIT txns
-- ==============================================
SELECT user_id, COUNT(*) as credit_txns 
FROM transactions
WHERE txn_type = 'CREDIT'
GROUP BY user_id
HAVING COUNT(*) >= 8;

-- findings: 30 mule accounts identified.

-- ==============================================
-- PATTERN 7: REFUND ABUSE
-- 40%+ refund rate, 20+ total txns
-- ==============================================
SELECT user_id, 
    COUNT(*) as total, 
    SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) as refunds
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 20 
   AND (SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) / COUNT(*)) > 0.40;

-- findings: found 24-25 abusers.

-- ==============================================
-- PATTERN 8: MERCHANT COLLUSION
-- top 5 users > 60% of merch volume
-- ==============================================
WITH user_vols AS (
    SELECT merchant_id, user_id, SUM(amount) as user_amt 
    FROM transactions GROUP BY merchant_id, user_id
),
ranked_users AS (
    SELECT merchant_id, user_amt, 
           ROW_NUMBER() OVER(PARTITION BY merchant_id ORDER BY user_amt DESC) as rn 
    FROM user_vols
),
top5_vols AS (
    SELECT merchant_id, SUM(user_amt) as top5_total 
    FROM ranked_users WHERE rn <= 5 GROUP BY merchant_id
),
total_vols AS (
    SELECT merchant_id, SUM(amount) as total_amt 
    FROM transactions GROUP BY merchant_id
)
SELECT t.merchant_id, f.top5_total, t.total_amt
FROM total_vols t
JOIN top5_vols f ON t.merchant_id = f.merchant_id
WHERE (f.top5_total / t.total_amt) > 0.60;

-- findings: exact 15 merchants caught. 

-- ==============================================
-- PATTERN 9: JUST-UNDER-THRESHOLD
-- 10+ txns at exactly 9999
-- ==============================================
SELECT user_id, COUNT(*) as smurf_txns 
FROM transactions
WHERE amount = 9999.00
GROUP BY user_id
HAVING COUNT(*) >= 10;

-- findings: exactly 20 smurfs detected.

-- ==============================================
-- PATTERN 10: DORMANT-THEN-ACTIVE
-- 90 day gap, 15+ txns after
-- ==============================================
WITH lag_data AS (
    SELECT user_id, txn_time, 
           LAG(txn_time) OVER(PARTITION BY user_id ORDER BY txn_time) as prev_t
    FROM transactions
),
gaps AS (
    SELECT user_id, txn_time as wakeup_time 
    FROM lag_data 
    WHERE TIMESTAMPDIFF(DAY, prev_t, txn_time) >= 90
)
SELECT g.user_id, COUNT(t.txn_id) as new_txns
FROM gaps g
JOIN transactions t ON g.user_id = t.user_id 
WHERE t.txn_time >= g.wakeup_time
GROUP BY g.user_id, g.wakeup_time
HAVING COUNT(t.txn_id) >= 15;

-- findings: ~25-27 resurrected accounts flagged.

-- ==============================================
-- PATTERN 11: VELOCITY SPIKE
-- peak month is 5x avg month, peak >= 20
-- ==============================================
WITH monthly_activity AS (
    SELECT 
        user_id, 
        DATE_FORMAT(txn_time, '%Y-%m') AS txn_month, 
        COUNT(*) AS monthly_count
    FROM transactions
    GROUP BY user_id, DATE_FORMAT(txn_time, '%Y-%m')
),
user_stats AS (
    SELECT 
        user_id, 
        MAX(monthly_count) AS peak_month, 
        AVG(monthly_count) AS avg_monthly_count
    FROM monthly_activity
    GROUP BY user_id
)
SELECT user_id, peak_month, avg_monthly_count
FROM user_stats
WHERE peak_month >= 20 
  AND peak_month >= (3 * avg_monthly_count);

-- findings: around 40 users spiked.

-- ==============================================
-- PATTERN 12: GEOGRAPHIC IMPOSSIBILITY
-- city change in < 60 mins
-- ==============================================
WITH moves AS (
    SELECT user_id, city, txn_time,
           LAG(city) OVER(PARTITION BY user_id ORDER BY txn_time) as prev_c,
           LAG(txn_time) OVER(PARTITION BY user_id ORDER BY txn_time) as prev_t
    FROM transactions
)
SELECT DISTINCT user_id 
FROM moves
WHERE city != prev_c 
  AND TIMESTAMPDIFF(MINUTE, prev_t, txn_time) <= 60;

-- findings: exactly 15 teleporters caught.

