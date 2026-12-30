
use insurance_claim_analysis;

select * from claims;

select * from policies;


with prem as (
SELECT policy_type, SUM(premium) AS total_premium
FROM policies
GROUP BY policy_type
),
 clm as (SELECT p.policy_type, SUM(c.claim_amount) AS total_claims
FROM claims c
JOIN policies p ON p.policy_id = c.policy_id
GROUP BY p.policy_type)
SELECT prem.policy_type, clm.total_claims, prem.total_premium,
       ROUND(clm.total_claims * 1.0 / prem.total_premium, 3) AS claim_ratio
FROM prem
JOIN clm ON clm.policy_type = prem.policy_type
ORDER BY claim_ratio DESC;

-- 2.  Approval rate by policy_type
SELECT p.policy_type,
       COUNT(*) AS total_claims,
       ROUND(100.0 * SUM(CASE WHEN c.status='Approved' THEN 1 ELSE 0 END) / COUNT(*), 2)
         AS approval_rate_all,
       ROUND(100.0 * SUM(CASE WHEN c.status='Approved' THEN 1 ELSE 0 END)
             / SUM(CASE WHEN c.status IN ('Approved','Rejected') THEN 1 ELSE 0 END), 2)
         AS approval_rate_decided
FROM claims c
JOIN policies p ON p.policy_id = c.policy_id
GROUP BY p.policy_type
ORDER BY approval_rate_decided DESC;


-- 3. Policies with more than one claim

SELECT p.policy_id, p.customer_name, p.policy_type,
       COUNT(c.claim_id) AS claim_count,
       round(SUM(c.claim_amount),2) AS total_claim_amount
FROM policies p
JOIN claims c ON c.policy_id = p.policy_id
GROUP BY p.policy_id, p.customer_name, p.policy_type
HAVING COUNT(c.claim_id) > 1
ORDER BY claim_count DESC, total_claim_amount DESC;


-- 4.  Average settlement_days: Approved vs Rejected
SELECT status,
       COUNT(*) AS claims,
       COUNT(settlement_days) AS claims_with_days,   -- non-NULL only
       ROUND(AVG(settlement_days), 1) AS avg_settlement_days
FROM claims
WHERE status IN ('Approved', 'Rejected')
GROUP BY status;


-- 5. Top 5 cities by claim amount and % share of total
-- The window SUM runs over all cities before LIMIT is applied,
-- so the share is against the grand total, not just the top 5.
SELECT p.city,
       SUM(c.claim_amount) AS city_claim_amount,
       ROUND(100.0 * SUM(c.claim_amount) / SUM(SUM(c.claim_amount)) OVER (), 2) AS pct_of_total
FROM claims c
JOIN policies p ON p.policy_id = c.policy_id
GROUP BY p.city
ORDER BY city_claim_amount DESC
LIMIT 5;

-- 5. [Hard] Top 5 cities by claim amount and % share of total (simple version)
SELECT p.city,
       SUM(c.claim_amount) AS city_claim_amount,
       ROUND(100.0 * SUM(c.claim_amount) / (SELECT SUM(claim_amount) FROM claims), 2) AS pct_of_total
FROM claims c
JOIN policies p ON p.policy_id = c.policy_id
GROUP BY p.city
ORDER BY city_claim_amount DESC
LIMIT 5;


SELECT COUNT(*) - COUNT(city) AS null_city FROM policies;
SELECT COUNT(*) - COUNT(claim_amount) AS null_amount,
       COUNT(*) - COUNT(settlement_days) AS null_days FROM claims;
SELECT DISTINCT status FROM claims;
SELECT COUNT(*) AS orphan_claims
FROM claims c LEFT JOIN policies p ON p.policy_id = c.policy_id
WHERE p.policy_id IS NULL;
