# RedFlag — The Fraud Files

**Role:** Fraud Analyst at PayFast (Simulated Indian Payment Aggregator)
**Dataset:** 200,000 transactions over 6 months

### Project Mission
I built a fraud detection engine using pure SQL. No ML, no Python. Just SQL queries with GROUP BY, HAVING, CASE WHEN, correlated subqueries, and window functions to catch 12 distinct fraud patterns hidden in the data.

### Patterns Detected Include:
* **Velocity fraud:** 30+ transactions per user per day.
* **Card testing:** 30+ sub-Rs 10 transactions in one day.
* **Money laundering:** Round-amount clustering.
* **Mule accounts:** Fast in/out transfers.
* **Structuring:** Avoiding KYC by staying just under the Rs 9,999 threshold.
* **Account Takeover:** Detected via velocity spikes and geographic impossibility.

*(See RedFlag_Sumit_Jain.sql for all 12 queries and findings)*
