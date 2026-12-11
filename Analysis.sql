SELECT *
FROM payment_attempts1;

SELECT *
FROM plans;

SELECT *
FROM refunds;

SELECT *
FROM subs;

SELECT *
FROM transactions1;

SELECT *
FROM usages u;

SELECT *
FROM users1;



-- Defining customers
SELECT 
	COUNT(DISTINCT u.user_id) total_signups, 
	COUNT(DISTINCT us.user_id) platform_explorers,
	COUNT(DISTINCT t.user_id) users_with_transactions,
    COUNT(DISTINCT CASE WHEN t.`status` = 'Successful' THEN t.user_id END) users_with_successful_transactions,
    COUNT(DISTINCT s.user_id) subscribed_users,
    COUNT(DISTINCT CASE WHEN s.`status` = 'Active' THEN s.user_id END) active_subscribed_users,
    COUNT(DISTINCT r.user_id) refunded_users,
    COUNT(DISTINCT CASE WHEN refund_reason LIKE 'customer request' THEN r.user_id END) users_that_requested_refunds  
FROM users1 u 
LEFT JOIN transactions1 t
	ON t.user_id = u.user_id
LEFT JOIN subs s
	ON s.user_id = u.user_id 
LEFT JOIN refunds r
	ON r.user_id = u.user_id
LEFT JOIN usages us
	ON us.user_id = u.user_id
;



-- Finding biggest contributor to revenue decline
WITH revenue AS(
SELECT 
	COUNT(DISTINCT s.user_id) customers,
    ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
    THEN amount
    ELSE 0
    END),2) amount_spent,
    QUARTER(start_date) quarters,
    YEAR(start_date) years
FROM users1 u
LEFT JOIN subs s
	ON s.user_id = u.user_id
LEFT JOIN transactions1 t
	ON u.user_id = t.user_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
GROUP BY QUARTER(start_date), YEAR(start_date)
ORDER BY years, quarters
)
SELECT
	years,
    quarters,
    customers,
    ROUND((customers- LAG(customers)OVER())/LAG(customers)OVER() * 100.0,2) customer_change,
    amount_spent,
    ROUND((amount_spent- LAG(amount_spent)OVER())/LAG(amount_spent)OVER() * 100.0,2) amount_change,
    ROUND(customers * amount_spent,2) revenue,
    ROUND(((customers * amount_spent)- LAG(customers * amount_spent)OVER())/LAG(customers * amount_spent)OVER() * 100.0,2) revenue_change    
FROM revenue
WHERE years IS NOT NULL
-- 2026, Q3 isn't complete as at time of this analysis
-- A decline in the amount spent (average spending per customer) is the cause of the revenue decline
;


 
 SELECT 
	COUNT(DISTINCT CASE WHEN start_date BETWEEN '2025-07-01' AND '2025-09-30'
			THEN s.user_id 
            ELSE NULL 
            END) Q3_,
	COUNT(DISTINCT CASE WHEN start_date BETWEEN '2025-10-01' AND '2025-12-31'
			THEN s.user_id 
            ELSE NULL 
            END) Q4_,
	ROUND(AVG(CASE WHEN attempt_status LIKE 'Success' AND start_date BETWEEN '2025-10-01' AND '2025-12-31'
			THEN amount
			ELSE 0
			END),2) amount_spent
 FROM users1 u
LEFT JOIN subs s
	ON s.user_id = u.user_id
LEFT JOIN transactions1 t
	ON u.user_id = t.user_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
 ;
 
 
 
 
 
 -- Drilling down in different aspects to find out where the amount spent per customer declined
 
 -- Inspecting Q3 2025 and Q4 2025, as they are the most recent occurance of revenue deline and average amount spent
 -- region
WITH region_dd AS(
 SELECT 
	DISTINCT region, 
    COUNT(DISTINCT CASE WHEN start_date >= '2025-07-01'
                    AND start_date < '2025-10-01'
                    THEN s.user_id
                    END) customers_Q3,
	ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
					AND start_date >= '2025-07-01'
                    AND start_date < '2025-10-01'
			THEN amount
			ELSE 0
			END),2) amount_spent_Q3,
    COUNT(DISTINCT CASE WHEN start_date >= '2025-10-01'
                    AND start_date < '2026-01-01'
                    THEN s.user_id
                    END) customers_Q4,      
    ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
					AND start_date >= '2025-10-01'
                    AND start_date < '2026-01-01'
			THEN amount
			ELSE 0
			END),2) amount_spent_Q4
FROM users1 u
LEFT JOIN subs s
	ON s.user_id = u.user_id
LEFT JOIN transactions1 t
	ON u.user_id = t.user_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
GROUP BY region
ORDER BY region
)
SELECT 
	*,
    ROUND((customers_Q4- customers_Q3)/customers_Q3 * 100.0,2) cpc,
    ROUND((amount_spent_Q4- amount_spent_Q3)/amount_spent_Q3 * 100.0,2) aspc
FROM region_dd
ORDER BY aspc 
;
-- Takeaways
-- Weak spots: Jos, Ilorin and Kano
-- Strong spots: Ibadan, Abuja, Enugu (only these 3 had increeased ASPC)


WITH tier_dd AS(
 SELECT 
	DISTINCT preferred_tier, 
    COUNT(DISTINCT CASE WHEN start_date >= '2025-07-01'
                    AND start_date < '2025-10-01'
                    THEN s.user_id
                    END) customers_Q3,
	ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
					AND start_date >= '2025-07-01'
                    AND start_date < '2025-10-01'
			THEN amount
			ELSE 0
			END),2) amount_spent_Q3,
    COUNT(DISTINCT CASE WHEN start_date >= '2025-10-01'
                    AND start_date < '2026-01-01'
                    THEN s.user_id
                    END) customers_Q4,      
    ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
					AND start_date >= '2025-10-01'
                    AND start_date < '2026-01-01'
			THEN amount
			ELSE 0
			END),2) amount_spent_Q4
FROM users1 u
LEFT JOIN subs s
	ON s.user_id = u.user_id
LEFT JOIN transactions1 t
	ON u.user_id = t.user_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
GROUP BY preferred_tier
ORDER BY preferred_tier
)
SELECT 
	*,
    ROUND((customers_Q4- customers_Q3)/customers_Q3 * 100.0,2) cpc,
    ROUND((amount_spent_Q4- amount_spent_Q3)/amount_spent_Q3 * 100.0,2) aspc
FROM tier_dd
ORDER BY aspc
-- Weakest spot: Standard (most severe)
;


WITH billing_dd AS(
 SELECT 
	DISTINCT billing_cycle, 
    COUNT(DISTINCT CASE WHEN start_date >= '2025-07-01'
                    AND start_date < '2025-10-01'
                    THEN s.user_id
                    END) customers_Q3,
	ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
					AND start_date >= '2025-07-01'
                    AND start_date < '2025-10-01'
			THEN amount
			ELSE 0
			END),2) amount_spent_Q3,
    COUNT(DISTINCT CASE WHEN start_date >= '2025-10-01'
                    AND start_date < '2026-01-01'
                    THEN s.user_id
                    END) customers_Q4,      
    ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
					AND start_date >= '2025-10-01'
                    AND start_date < '2026-01-01'
			THEN amount
			ELSE 0
			END),2) amount_spent_Q4
FROM users1 u
LEFT JOIN subs s
	ON s.user_id = u.user_id
LEFT JOIN transactions1 t
	ON u.user_id = t.user_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
LEFT JOIN plans ps
	ON ps.plan_id = t.plan_id
GROUP BY billing_cycle
ORDER BY billing_cycle
)
SELECT 
	*,
    ROUND((customers_Q4- customers_Q3)/customers_Q3 * 100.0,2) cpc,
    ROUND((amount_spent_Q4- amount_spent_Q3)/amount_spent_Q3 * 100.0,2) aspc
FROM billing_dd
ORDER BY aspc
-- Weaker spot: Annual billing cycle
;


WITH channel_dd AS(
 SELECT 
	DISTINCT acquisition_channel, 
    COUNT(DISTINCT CASE WHEN start_date >= '2025-07-01'
                    AND start_date < '2025-10-01'
                    THEN s.user_id
                    END) customers_Q3,
	ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
					AND start_date >= '2025-07-01'
                    AND start_date < '2025-10-01'
			THEN amount
			ELSE 0
			END),2) amount_spent_Q3,
    COUNT(DISTINCT CASE WHEN start_date >= '2025-10-01'
                    AND start_date < '2026-01-01'
                    THEN s.user_id
                    END) customers_Q4,      
    ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
					AND start_date >= '2025-10-01'
                    AND start_date < '2026-01-01'
			THEN amount
			ELSE 0
			END),2) amount_spent_Q4
FROM users1 u
LEFT JOIN subs s
	ON s.user_id = u.user_id
LEFT JOIN transactions1 t
	ON u.user_id = t.user_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
GROUP BY acquisition_channel
ORDER BY acquisition_channel
)
SELECT 
	*,
    ROUND((customers_Q4- customers_Q3)/customers_Q3 * 100.0,2) cpc,
    ROUND((amount_spent_Q4- amount_spent_Q3)/amount_spent_Q3 * 100.0,2) aspc
FROM channel_dd
ORDER BY aspc
-- Takeaway: 
-- Weak spots: Google ads, Organic and Instagram
-- Strong spots: Affliates (only this had increased ASPC)
-- Facebook and emails had slighty declined ASPC
;



WITH device AS(
 SELECT 
	DISTINCT device_type, 
    COUNT(DISTINCT CASE WHEN start_date >= '2025-07-01'
                    AND start_date < '2025-10-01'
                    THEN s.user_id
                    END) customers_Q3,
	ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
					AND start_date >= '2025-07-01'
                    AND start_date < '2025-10-01'
			THEN amount
			ELSE 0
			END),2) amount_spent_Q3,
    COUNT(DISTINCT CASE WHEN start_date >= '2025-10-01'
                    AND start_date < '2026-01-01'
                    THEN s.user_id
                    END) customers_Q4,      
    ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
					AND start_date >= '2025-10-01'
                    AND start_date < '2026-01-01'
			THEN amount
			ELSE 0
			END),2) amount_spent_Q4
FROM users1 u
LEFT JOIN subs s
	ON s.user_id = u.user_id
LEFT JOIN transactions1 t
	ON u.user_id = t.user_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
GROUP BY device_type
ORDER BY device_type
)
SELECT 
	*,
    ROUND((customers_Q4- customers_Q3)/customers_Q3 * 100.0,2) cpc,
    ROUND((amount_spent_Q4- amount_spent_Q3)/amount_spent_Q3 * 100.0,2) aspc
FROM device
ORDER BY aspc 
;
-- Weaker spot: IOS



WITH version AS(
 SELECT 
	DISTINCT app_version, 
    COUNT(DISTINCT CASE WHEN start_date >= '2025-07-01'
                    AND start_date < '2025-10-01'
                    THEN s.user_id
                    END) customers_Q3,
	ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
					AND start_date >= '2025-07-01'
                    AND start_date < '2025-10-01'
			THEN amount
			ELSE 0
			END),2) amount_spent_Q3,
    COUNT(DISTINCT CASE WHEN start_date >= '2025-10-01'
                    AND start_date < '2026-01-01'
                    THEN s.user_id
                    END) customers_Q4,      
    ROUND(AVG(CASE WHEN attempt_status LIKE 'Success'
					AND start_date >= '2025-10-01'
                    AND start_date < '2026-01-01'
			THEN amount
			ELSE 0
			END),2) amount_spent_Q4
FROM users1 u
LEFT JOIN subs s
	ON s.user_id = u.user_id
LEFT JOIN transactions1 t
	ON u.user_id = t.user_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
GROUP BY app_version
ORDER BY app_version
)
SELECT 
	*,
    ROUND((customers_Q4- customers_Q3)/customers_Q3 * 100.0,2) cpc,
    ROUND((amount_spent_Q4- amount_spent_Q3)/amount_spent_Q3 * 100.0,2) aspc
FROM version
ORDER BY aspc 
;
-- Weak version: 4.0.0, 4.2.1, 4.3.1 
-- Strong version: 4.1.0  (only one with positive ASPC)


-- After drilling down, we discovered most of the segments did poorly excluding:
-- Region: Ibadan, Abuja, Enugu
-- Version: 4.1.0.
-- Acquisition channel: Affliate (Facebook and emails had slighty declined ASPC)


-- But the most declined segments amongst them were:
-- Region: Jos, Ilorin and Kano
-- Preferred tier: Standard 
-- Billing cycle: Annual
-- Acquisition channel: Google ads, Organic and Instagram
-- Version: 4.3.1.
-- Device type: IOS



-- Inspecting churn
WITH customers AS( 
SELECT 
	DISTINCT s.user_id,
    QUARTER(start_date) quarters,
    start_date,
    YEAR(start_date) years
FROM subs s
WHERE start_date >= '2025-07-01'
AND start_date < '2026-04-01'
),
Q4_customers AS(
SELECT 
    DISTINCT user_id Q4_customers,
    Years,
    Quarters
FROM customers
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
),
added AS(
SELECT 
	DISTINCT rn.user_id added,
    QUARTER(DATE_SUB(rn.start_date, INTERVAL 1 QUARTER)) quarters,
    YEAR(rn.start_date) years 
FROM customers rn
LEFT JOIN customers ad
	ON rn.user_id = ad.user_id
    AND ad.quarters = QUARTER(DATE_SUB(rn.start_date, INTERVAL 1 QUARTER))
WHERE rn.start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND ad.user_id IS NULL
ORDER BY added
),
churned AS(
SELECT 
	DISTINCT rn.user_id churned,
    QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) quarters,
    YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) years
FROM customers rn
LEFT JOIN customers ad
	ON rn.user_id = ad.user_id
	AND QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) = ad.quarters
    AND YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) = ad.years
WHERE rn.start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND ad.user_id IS NULL
ORDER BY churned
),
base AS(
SELECT COUNT(added) new_signups,
COUNT(Q4_customers) total_customers, 
COUNT(churned) non_repeat
FROM Q4_customers qc
LEFT JOIN added a
	ON q4_customers = added
LEFT JOIN churned c
	ON q4_customers = churned
)
SELECT 
	total_customers - new_signups opening_customers,
    new_signups,
    ROUND(new_signups/total_customers * 100.0,2) acquisition_rate,
    100.0 - ROUND(new_signups/total_customers * 100.0,2) non_acquired,
    total_customers,
    non_repeat,
    ROUND(non_repeat/total_customers * 100.0,2) churn_rate,
    100.0 - ROUND(non_repeat/total_customers * 100.0,2) repeated
FROM base
;
-- Discovered, the problem is not an acquisition problem, rather a churn problem
-- 83.67% churned
-- Due to the 82.76% acquisition rate, it is realized the company has a leaky bucket syndrome 



-- Testing hypothesis to why amount spent per customer declined

-- Is it due to network issues in regions?
WITH NIC AS(
SELECT 
	COUNT(DISTINCT s.user_id) total_customers,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR t.`status` LIKE 'failed') THEN s.user_id END) network_issued,
    QUARTER(start_date) quarters,
    YEAR(start_date) years
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
WHERE start_date >= '2025-010-01'
AND start_date < '2026-01-01'
GROUP BY QUARTER(start_date),
    YEAR(start_date)
)
SELECT 
	total_customers,
    network_issued,
    ROUND(network_issued/total_customers * 100.0,2) network_issue_rate
FROM NIC
;
-- 64.07% of customers (by our data and metric) experienced network issues

WITH NIC AS(
SELECT 
	COUNT(DISTINCT s.user_id) total_customers,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR t.`status` LIKE 'failed') THEN s.user_id END) network_issued,
    region,
    QUARTER(start_date) quarters,
    YEAR(start_date) years
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
WHERE start_date >= '2025-010-01'
AND start_date < '2026-01-01'
GROUP BY QUARTER(start_date),
    YEAR(start_date), region
)
SELECT 
	region,
    total_customers,
    network_issued,
    ROUND(network_issued/total_customers * 100.0,2) network_issue_rate,
    RANK() OVER(ORDER BY ROUND(network_issued/total_customers * 100.0,2) DESC) ranking
FROM NIC
ORDER BY network_issue_rate DESC
;
-- Kano and Jos with intense network issues had a decline in ASPC
-- Abuja had less network issues and increased ASPC 


-- Is it due to economic constraint in a particular region?
WITH ECU AS(
SELECT 
	COUNT(DISTINCT s.user_id) total_customers,
    COUNT(DISTINCT CASE WHEN (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN s.user_id END) economically_challenged,
	QUARTER(start_date) quarters,
    YEAR(start_date) years
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
GROUP BY QUARTER(start_date), YEAR(start_date)
)
SELECT 
	total_customers,
    economically_challenged,
    ROUND(economically_challenged/total_customers * 100.0,2) ECUR
FROM ECU
;
-- 57.89% users are economically constrained
WITH ECU AS(
SELECT 
	COUNT(DISTINCT s.user_id) total_customers,
    COUNT(DISTINCT CASE WHEN (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN s.user_id END) economically_challenged,
	region,
    QUARTER(start_date) quarters,
    YEAR(start_date) years
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
GROUP BY QUARTER(start_date), YEAR(start_date), region
)
SELECT 
	region,
    total_customers,
    economically_challenged,
    ROUND(economically_challenged/total_customers * 100.0,2) ECUR
FROM ECU
ORDER BY ECUR DESC
;
-- Ilorin users are the most econoically contrained, only them correlates with both economically constrained and reduced ASPC
-- Abuja and Enugu users are the least economically constrained, with Ibadan slightly less constraint and equally show less signs to reduces ASPC




-- Is it due to lags, bugs and other technical failures with a particular app version or device type?
WITH wbugs AS(
SELECT 
	COUNT(DISTINCT s.user_id) total_customers,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN s.user_id END) users_wbugs,
    QUARTER(start_date) quarters,
    YEAR(start_date) years
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
GROUP BY QUARTER(start_date), YEAR(start_date)
)
SELECT 
	total_customers,
    users_wbugs,
    ROUND(users_wbugs/total_customers * 100.0,2) bug_rate
FROM wbugs
ORDER BY bug_rate DESC
;
-- 97.22% users experienced a bug, lag or some technical failure
WITH wbugs AS(
SELECT 
	COUNT(DISTINCT s.user_id) total_customers,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN s.user_id END) users_wbugs,
    app_version,
    QUARTER(start_date) quarters,
    YEAR(start_date) years
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
GROUP BY QUARTER(start_date), YEAR(start_date), app_version
)
SELECT 
	app_version,
    total_customers,
    users_wbugs,
    ROUND(users_wbugs/total_customers * 100.0,2) bug_rate
FROM wbugs
ORDER BY bug_rate DESC
;
-- 4.2.1 are supported
-- 4.1.0. correlates as having less bugs and increased ASPC 


WITH wbugs AS(
SELECT 
	COUNT(DISTINCT s.user_id) total_customers,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN s.user_id END) users_wbugs,
    QUARTER(start_date) quarters,
    YEAR(start_date) years
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
GROUP BY QUARTER(start_date), YEAR(start_date)
)
SELECT 
	total_customers,
    users_wbugs,
    ROUND(users_wbugs/total_customers * 100.0,2) bug_rate
FROM wbugs
ORDER BY bug_rate DESC
;
-- 97.22% users experienced a bug, lag or some technical failure
WITH wbugs AS(
SELECT 
	COUNT(DISTINCT s.user_id) total_customers,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN s.user_id END) users_wbugs,
    device_type,
    QUARTER(start_date) quarters,
    YEAR(start_date) years
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
GROUP BY QUARTER(start_date), YEAR(start_date), device_type
)
SELECT 
	device_type,
    total_customers,
    users_wbugs,
    ROUND(users_wbugs/total_customers * 100.0,2) bug_rate
FROM wbugs
ORDER BY bug_rate DESC
;
-- Ios devices have many bugs and equally reduced ASPC




-- Are customers unsatisfied with their sub type?
WITH unsatisfied AS(
SELECT 
	COUNT(DISTINCT s.user_id) total_customers,
    COUNT(DISTINCT CASE WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN s.user_id END) unsatisfied,
    QUARTER(start_date) quarters,
    YEAR(start_date) years
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
GROUP BY QUARTER(start_date), YEAR(start_date)
)
SELECT 
	total_customers,
    Unsatisfied,
    ROUND(unsatisfied/total_customers * 100.0,2) cancelled_rate
FROM unsatisfied
ORDER BY cancelled_rate DESC
;
-- 81.06% of users were unsatisfied with there plans
WITH unsatisfied AS(
SELECT 
	COUNT(DISTINCT s.user_id) total_customers,
    COUNT(DISTINCT CASE WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN s.user_id END) unsatisfied,
    preferred_tier,
    QUARTER(start_date) quarters,
    YEAR(start_date) years
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
GROUP BY QUARTER(start_date), YEAR(start_date), preferred_tier
)
SELECT 
	preferred_tier,
    total_customers,
    Unsatisfied,
    ROUND(unsatisfied/total_customers * 100.0,2) cancelled_rate
FROM unsatisfied
ORDER BY cancelled_rate DESC
;
-- Standard fits the profile, most cancelled and most declined in ASPC
-- Supported



-- Are we bring customers in without good conversions?
WITH cus AS(
SELECT 
	COUNT(DISTINCT u.user_id) total_signups, 
    COUNT(DISTINCT CASE WHEN s.`status` = 'Active' THEN s.user_id END) active_subscribed_users
 FROM users1 u 
LEFT JOIN subs s
	ON s.user_id = u.user_id 
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
)
SELECT 
	total_signups,
    active_subscribed_users,
    ROUND(active_subscribed_users/total_signups * 100.0,2) rate
FROM cus
;
-- 55.78% of users brought are converted
WITH cus AS(
SELECT 
	COUNT(DISTINCT u.user_id) total_signups, 
    COUNT(DISTINCT CASE WHEN s.`status` = 'Active' THEN s.user_id END) active_subscribed_users,
    acquisition_channel
 FROM users1 u 
LEFT JOIN subs s
	ON s.user_id = u.user_id 
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
GROUP BY acquisition_channel
)
SELECT 
	acquisition_channel,
    total_signups,
    active_subscribed_users,
    ROUND(active_subscribed_users/total_signups * 100.0,2) rate
FROM cus
ORDER BY rate 
;
-- Not supported


WITH cus AS(
SELECT 
	COUNT(DISTINCT u.user_id) total_signups, 
    COUNT(DISTINCT CASE WHEN refund_reason LIKE 'Customer request' AND refund_status LIKE 'Approved' THEN s.user_id END) misinformed_users
 FROM users1 u 
LEFT JOIN subs s
	ON s.user_id = u.user_id
LEFT JOIN refunds r
	ON r.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
)
SELECT 
	total_signups,
	misinformed_users,
    ROUND(misinformed_users/total_signups * 100.0,2) rate
FROM cus
;
-- 0.97%
WITH cus AS(
SELECT 
	acquisition_channel,
    COUNT(DISTINCT u.user_id) total_signups, 
    COUNT(DISTINCT CASE WHEN refund_reason LIKE 'Customer request' AND refund_status LIKE 'Approved' THEN s.user_id END) misinformed_users
 FROM users1 u 
LEFT JOIN subs s
	ON s.user_id = u.user_id
LEFT JOIN refunds r
	ON r.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
GROUP BY acquisition_channel
)
SELECT 
	acquisition_channel,
    total_signups,
	misinformed_users,
    ROUND(misinformed_users/total_signups * 100.0,2) rate
FROM cus
ORDER BY rate DESC
;
-- Not suppprted





-- Analyzing for causation behind correlation


-- Checking bout network issues and lags/bugs
-- What amount of users in regions with network issues experiencing bugs/lags
WITH NIL AS(
SELECT 
	COUNT(DISTINCT s.user_id) total,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR t.`status` LIKE 'failed') THEN s.user_id END) network_issues,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN s.user_id END) lags,
	COUNT(DISTINCT CASE WHEN ((attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) 
					AND (attempt_number > 1 OR t.`status` LIKE 'failed'))
		  THEN s.user_id
          END) issues
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
)
SELECT 
	total,
    network_issues,
    lags,
    issues,
    ROUND(issues/total * 100.0,2) NIB
FROM NIL;
-- 65.90% of users with lags and bugs are experiencing network issues 

WITH NIL AS(
SELECT 
	region,
    app_version,
    COUNT(DISTINCT s.user_id) total,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR t.`status` LIKE 'failed') THEN s.user_id END) network_issues,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN s.user_id END) lags,
	COUNT(DISTINCT CASE WHEN ((attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) 
					AND (attempt_number > 1 OR t.`status` LIKE 'failed'))
		  THEN s.user_id
          END) issues
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND region IN ('Kano', 'Jos', 'Abuja', 'Ilorin')
AND app_version IN ('4.2.1', '4.1.0')
AND device_type LIKE 'IOS'
GROUP BY region, app_version
)
SELECT 
	region,
    app_version,
    total,
    network_issues,
    lags,
    issues,
    ROUND(issues/total * 100.0,2) NIB
FROM NIL
WHERE issues/total * 100.0 > 63.82
ORDER BY NIB DESC
;
-- It is established that IOS users in Jos using version 4.2.1 are facing more bugs/lags and experiencing network issues more than the average user
-- Even when using the better version IOS users in Jos stil face more bugs than the average user
-- Their best option? Jos users so stick to the version 4.2.1 of the web version
-- And Abuja all over mobile platform especially version 4.1.0 are facing less bugs/lags and less experiencing network issues compared to the average users.




-- Checking bout economic contraints and poor conversion rates
-- Are customers gotten from constrained regions not staying?
WITH NIL AS(
SELECT 
    COUNT(DISTINCT s.user_id) total,
    COUNT(DISTINCT CASE WHEN (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN s.user_id END) economically_challenged,
    COUNT(DISTINCT CASE WHEN s.`status` = 'Active' THEN s.user_id END) active_subscribed_users,
	COUNT(DISTINCT CASE WHEN ((s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade')) 
			AND s.`status` = 'Active' THEN s.user_id END) aecc
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
)
SELECT 
    total,
    economically_challenged,
    active_subscribed_users,
    aecc,
    ROUND(aecc/total * 100.0,2) issues 
FROM NIL
;
-- 29.34% of all customers are both economically constrained but were able to be converted

WITH NIL AS(
SELECT 
    region,
    COUNT(DISTINCT s.user_id) total,
    COUNT(DISTINCT CASE WHEN (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN s.user_id END) economically_challenged,
    COUNT(DISTINCT CASE WHEN s.`status` = 'Active' THEN s.user_id END) active_subscribed_users,
	COUNT(DISTINCT CASE WHEN ((s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade')) 
			AND s.`status` = 'Active' THEN s.user_id END) aecc
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND acquisition_channel LIKE 'organic'
GROUP BY region
)
SELECT 
    region,
    total,
    economically_challenged,
    active_subscribed_users,
    aecc,
    ROUND(aecc/total * 100.0,2) issues 
FROM NIL
;
-- Not supported, coincidence




-- Checking bout misinformed customers and dissatified
-- Is organic acquisition channel misinforming new signups and hence making them unsatisfied?
WITH NIL AS(
SELECT 
    COUNT(DISTINCT s.user_id) total,
	COUNT(DISTINCT CASE WHEN refund_reason LIKE 'Customer request' AND refund_status LIKE 'Approved' THEN s.user_id END) misinformed,
    COUNT(DISTINCT CASE WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN s.user_id END) unsatisfied,
	COUNT(DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (refund_reason LIKE 'Customer request' AND refund_status LIKE 'Approved') THEN s.user_id END) mad
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
LEFT JOIN refunds r
	ON r.user_id = u.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
)
SELECT 
    total,
    misinformed,
    unsatisfied,
    mad,
    ROUND(mad/total * 100.0,2) rate
FROM NIL
;
-- 0.79% of customers where misinformed and were unsatisfied with their subscription
WITH NIL AS(
SELECT 
    preferred_tier,
    COUNT(DISTINCT s.user_id) total,
	COUNT(DISTINCT CASE WHEN refund_reason LIKE 'Customer request' AND refund_status LIKE 'Approved' THEN s.user_id END) misinformed,
    COUNT(DISTINCT CASE WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN s.user_id END) unsatisfied,
	COUNT(DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (refund_reason LIKE 'Customer request' AND refund_status LIKE 'Approved') THEN s.user_id END) mad
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
LEFT JOIN refunds r
	ON r.user_id = u.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND acquisition_channel LIKE 'Organic'
GROUP BY preferred_tier
)
SELECT 
    preferred_tier,
    total,
    misinformed,
    unsatisfied,
    mad,
    ROUND(mad/total * 100.0,2) rate
FROM NIL
;
-- Customers using the stamdard plan which were organicly acquired were misinformed and dissatisfied
-- A customer survey and brief tutorial/ breakground of the platform should be ennacted to avoid dissatisfaCtion, especially users trying the standard plan.
-- Supported





-- Checking bout economic constraints and dissatisfaction
-- Are customers in regions experiencing economic contraints dissatisfied with the subscription
WITH NIL AS(
SELECT 
    COUNT(DISTINCT s.user_id) total,
    COUNT(DISTINCT CASE WHEN (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN s.user_id END) economically_constrained,
    COUNT(DISTINCT CASE WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN s.user_id END) unsatisfied,
	COUNT(DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN s.user_id END) ecus
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
)
SELECT 
    total,
    economically_constrained,
    unsatisfied,
    ecus,
    ROUND(ecus/total * 100.0,2) rate
FROM NIL
;
-- 54.75% of customers are economically constrained and unsatisfied with their subscription
WITH NIL AS(
SELECT 
    region,
    COUNT(DISTINCT s.user_id) total,
    COUNT(DISTINCT CASE WHEN (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN s.user_id END) economically_constrained,
    COUNT(DISTINCT CASE WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN s.user_id END) unsatisfied,
	COUNT(DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN s.user_id END) ecus
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND region IN ('Abuja', 'Kano', 'Jos', 'Ilorin')
GROUP BY region
)
SELECT 
    region,
    total,
    economically_constrained,
    unsatisfied,
    ecus,
    ROUND(ecus/total * 100.0,2) rate
FROM NIL
;
-- Ilorin users are more unsatisfied than the average customer due to their economic constrain
-- Investigate why
-- Abuja users are fine




-- Checking bout network issues and dissatisfaction 
-- Are customers experiencing network issues generally dissatified?
WITH NIL AS(
SELECT 
    COUNT(DISTINCT s.user_id) total,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR t.`status` LIKE 'failed') THEN s.user_id END) network_issues,
    COUNT(DISTINCT CASE WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN s.user_id END) unsatisfied,
	COUNT(DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (attempt_number > 1 OR t.`status` LIKE 'failed') THEN s.user_id END) ecus
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
)
SELECT 
    total,
    network_issues,
    unsatisfied,
    ecus,
    ROUND(ecus/total * 100.0,2) rate
FROM NIL
;
-- 44.10% of customers are having network issues and are unsatisfied
WITH NIL AS(
SELECT 
    region,
    COUNT(DISTINCT s.user_id) total,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR t.`status` LIKE 'failed') THEN s.user_id END) network_issues,
    COUNT(DISTINCT CASE WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN s.user_id END) unsatisfied,
	COUNT(DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (attempt_number > 1 OR t.`status` LIKE 'failed') THEN s.user_id END) ecus
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND region IN ('Abuja', 'Ilorin', 'Kano', 'Jos')
GROUP BY region
)
SELECT 
    region,
    total,
    network_issues,
    unsatisfied,
    ecus,
    ROUND(ecus/total * 100.0,2) rate
FROM NIL
;
-- Kano users are more unsatisfied than the average customer due to their network issues
-- Abuja users are fine




-- Checking bout lags/bugs and dissatisfactory
-- Are the bugs and lags making a particular set of users unsatisfied?
WITH NIL AS(
SELECT 
    COUNT(DISTINCT s.user_id) total,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN s.user_id END) lags,
    COUNT(DISTINCT CASE WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN s.user_id END) unsatisfied,
	COUNT(DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN s.user_id END) lnu
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
)
SELECT 
    total,
    lags,
    unsatisfied,
    lnu,
    ROUND(lnu/total * 100.0,2) rate
FROM NIL
;
-- 78.83% of users are unsatified as they experience bugs and lags
WITH NIL AS(
SELECT 
    app_version,
    COUNT(DISTINCT s.user_id) total,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN s.user_id END) lags,
    COUNT(DISTINCT CASE WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN s.user_id END) unsatisfied,
	COUNT(DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN s.user_id END) lnu
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND app_version IN ('4.2.1', '4.1.0')
AND device_type LIKE 'IOS'
GROUP BY app_version
)
SELECT 
    app_version,
    total,
    lags,
    unsatisfied,
    lnu,
    ROUND(lnu/total * 100.0,2) rate
FROM NIL
;
-- Not supported, a coincidence






-- Checking the finanical impact of happenings
-- Happenings: Network issues and bugs/lags
-- Misinformed and dissatisfied
-- Economic constraints and dissatisfied
-- Network issues and dissatisfied

-- Check the churn rate of these aspects and find out which drove the revenue decline and quantify the potential risk or the damage done
-- Churned customer * ASPC
-- Also check for percentage points to know the severity of the impact
-- Average churn is 83.67% for Q4






-- Inspecting churn of Network issues and bugs/lags
WITH NIB_customers AS( 
SELECT 
	DISTINCT(CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) 
					AND (attempt_number > 1 OR t.`status` LIKE 'failed')
			THEN s.user_id
            END) user_id,
    QUARTER(start_date) quarters,
    start_date,
    YEAR(start_date) years
FROM subs s
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages u 
	ON u.user_id = s.user_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-04-01'
),
Q4_customers AS(
SELECT 
    DISTINCT user_id Q4_customers,
    Years,
    Quarters
FROM NIB_customers
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
),
churned AS(
SELECT 
	DISTINCT rn.user_id churned,
    QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) quarters,
    YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) years
FROM NIB_customers rn
LEFT JOIN NIB_customers ad
	ON rn.user_id = ad.user_id
	AND QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) = ad.quarters
    AND YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) = ad.years
WHERE rn.start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND ad.user_id IS NULL
ORDER BY churned
),
base AS(
SELECT 
COUNT(Q4_customers) total_customers, 
COUNT(churned) non_repeat
FROM Q4_customers qc
LEFT JOIN churned c
	ON q4_customers = churned
)
SELECT 
	total_customers,
    non_repeat,
    ROUND(non_repeat/total_customers * 100.0,2) churn_rate
FROM base
;-- 89.57% of customers experiencing bugs/lags and network issues in specific regions churned

WITH NIB_customers AS( 
SELECT 
	DISTINCT(CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) 
					AND (attempt_number > 1 OR t.`status` LIKE 'failed')
			THEN s.user_id
            END) user_id
FROM subs s
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages u 
	ON u.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'    
),
Not_affected AS(
SELECT DISTINCT s.user_id total, start_date, QUARTER(start_date) quarters, YEAR(start_date) years
FROM subs s
LEFT JOIN NIB_customers nc
	ON nc.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2026-03-31'
AND nc.user_id IS NULL 
),
Q4_na_customers AS(
SELECT DISTINCT total total_na
FROM not_affected n
LEFT JOIN subs s
	ON n.total = s.user_id
WHERE n.start_date BETWEEN '2025-10-01' AND '2025-12-31'
),
churned AS(
SELECT 
	DISTINCT rn.total churned,
    QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) quarters,
    YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) years
FROM not_affected rn
LEFT JOIN not_affected ad
	ON rn.total = ad.total
	AND QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) = ad.quarters
    AND YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) = ad.years
WHERE rn.start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND ad.total IS NULL
ORDER BY churned
),
base AS(
SELECT 
COUNT(total_na) total_customers, 
COUNT(churned) non_repeat
FROM Q4_na_customers qc
LEFT JOIN churned c
	ON total_na = churned
)
SELECT 
	total_customers,
    non_repeat,
    ROUND(non_repeat/total_customers * 100.0,2) churn_rate
FROM base
;

-- Total customers who experienced network issues and lag/bugs had a churn rate of 89.57%
-- Those who didn't had a churn rate of 83.95%
-- A percentage point difference of 5.62




-- Misinformed and dissatisfied
WITH NIB_customers AS( 
SELECT 
	DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (refund_reason LIKE 'Customer request' AND refund_status LIKE 'Approved') THEN s.user_id END user_id,
    QUARTER(start_date) quarters,
    start_date,
    YEAR(start_date) years
FROM subs s
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages u 
	ON u.user_id = s.user_id
LEFT JOIN refunds r
	ON r.user_id = s.user_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-04-01'
),
Q4_customers AS(
SELECT 
    DISTINCT user_id Q4_customers,
    Years,
    Quarters
FROM NIB_customers
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
),
churned AS(
SELECT 
	DISTINCT rn.user_id churned,
    QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) quarters,
    YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) years
FROM NIB_customers rn
LEFT JOIN NIB_customers ad
	ON rn.user_id = ad.user_id
	AND QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) = ad.quarters
    AND YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) = ad.years
WHERE rn.start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND ad.user_id IS NULL
ORDER BY churned
),
base AS(
SELECT 
COUNT(Q4_customers) total_customers, 
COUNT(churned) non_repeat
FROM Q4_customers qc
LEFT JOIN churned c
	ON q4_customers = churned
)
SELECT 
	total_customers,
    non_repeat,
    ROUND(non_repeat/total_customers * 100.0,2) churn_rate
FROM base
;-- 69.23% of customers who were misled and dissatisfied churned

WITH NIB_customers AS( 
SELECT 
	DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (refund_reason LIKE 'Customer request' AND refund_status LIKE 'Approved') THEN s.user_id END user_id
FROM subs s
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages u 
	ON u.user_id = s.user_id
LEFT JOIN refunds r
	ON r.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'    
),
Not_affected AS(
SELECT DISTINCT s.user_id total, start_date, QUARTER(start_date) quarters, YEAR(start_date) years
FROM subs s
LEFT JOIN NIB_customers nc
	ON nc.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2026-03-31'
AND nc.user_id IS NULL 
),
Q4_na_customers AS(
SELECT DISTINCT total total_na
FROM not_affected n
LEFT JOIN subs s
	ON n.total = s.user_id
WHERE n.start_date BETWEEN '2025-10-01' AND '2025-12-31'
),
churned AS(
SELECT 
	DISTINCT rn.total churned,
    QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) quarters,
    YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) years
FROM not_affected rn
LEFT JOIN not_affected ad
	ON rn.total = ad.total
	AND QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) = ad.quarters
    AND YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) = ad.years
WHERE rn.start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND ad.total IS NULL
ORDER BY churned
),
base AS(
SELECT 
COUNT(total_na) total_customers, 
COUNT(churned) non_repeat
FROM Q4_na_customers qc
LEFT JOIN churned c
	ON total_na = churned
)
SELECT 
	total_customers,
    non_repeat,
    ROUND(non_repeat/total_customers * 100.0,2) churn_rate
FROM base;
-- Total customers who were misled and dissatisfied had a churn rate of 69.23%
-- Those who didn't had a churn rate of 83.84%
-- A percentage point difference of - 14.61
-- A negligible problem



-- Economic constraints and dissatisfied
WITH NIB_customers AS( 
SELECT 
	DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN s.user_id END user_id,
    QUARTER(start_date) quarters,
    start_date,
    YEAR(start_date) years
FROM subs s
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages u 
	ON u.user_id = s.user_id
LEFT JOIN refunds r
	ON r.user_id = s.user_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-04-01'
),
Q4_customers AS(
SELECT 
    DISTINCT user_id Q4_customers,
    Years,
    Quarters
FROM NIB_customers
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
),
churned AS(
SELECT 
	DISTINCT rn.user_id churned,
    QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) quarters,
    YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) years
FROM NIB_customers rn
LEFT JOIN NIB_customers ad
	ON rn.user_id = ad.user_id
	AND QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) = ad.quarters
    AND YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) = ad.years
WHERE rn.start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND ad.user_id IS NULL
ORDER BY churned
),
base AS(
SELECT 
COUNT(Q4_customers) total_customers, 
COUNT(churned) non_repeat
FROM Q4_customers qc
LEFT JOIN churned c
	ON q4_customers = churned
)
SELECT 
	total_customers,
    non_repeat,
    ROUND(non_repeat/total_customers * 100.0,2) churn_rate
FROM base
;-- 89.72% of customers who were constrained economically and dissatisfied churned
WITH NIB_customers AS( 
SELECT 
	DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN s.user_id END user_id
FROM subs s
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages u 
	ON u.user_id = s.user_id
LEFT JOIN refunds r
	ON r.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'    
),
Not_affected AS(
SELECT DISTINCT s.user_id total, start_date, QUARTER(start_date) quarters, YEAR(start_date) years
FROM subs s
LEFT JOIN NIB_customers nc
	ON nc.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2026-03-31'
AND nc.user_id IS NULL 
),
Q4_na_customers AS(
SELECT DISTINCT total total_na
FROM not_affected n
LEFT JOIN subs s
	ON n.total = s.user_id
WHERE n.start_date BETWEEN '2025-10-01' AND '2025-12-31'
),
churned AS(
SELECT 
	DISTINCT rn.total churned,
    QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) quarters,
    YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) years
FROM not_affected rn
LEFT JOIN not_affected ad
	ON rn.total = ad.total
	AND QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) = ad.quarters
    AND YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) = ad.years
WHERE rn.start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND ad.total IS NULL
ORDER BY churned
),
base AS(
SELECT 
COUNT(total_na) total_customers, 
COUNT(churned) non_repeat
FROM Q4_na_customers qc
LEFT JOIN churned c
	ON total_na = churned
)
SELECT 
	total_customers,
    non_repeat,
    ROUND(non_repeat/total_customers * 100.0,2) churn_rate
FROM base;
-- 83.42% 

-- Total customers who constrained economically and were unsatisfied had a churn rate of 89.72%
-- Those who didn't had a churn rate of 83.42%
-- A percentage point difference of 6.3



-- Network issues and dissatisfied
WITH NIB_customers AS( 
SELECT 
	DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (attempt_number > 1 OR t.`status` LIKE 'failed') THEN s.user_id END user_id,
    QUARTER(start_date) quarters,
    start_date,
    YEAR(start_date) years
FROM subs s
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages u 
	ON u.user_id = s.user_id
LEFT JOIN refunds r
	ON r.user_id = s.user_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-04-01'
),
Q4_customers AS(
SELECT 
    DISTINCT user_id Q4_customers,
    Years,
    Quarters
FROM NIB_customers
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
),
churned AS(
SELECT 
	DISTINCT rn.user_id churned,
    QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) quarters,
    YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) years
FROM NIB_customers rn
LEFT JOIN NIB_customers ad
	ON rn.user_id = ad.user_id
	AND QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) = ad.quarters
    AND YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) = ad.years
WHERE rn.start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND ad.user_id IS NULL
ORDER BY churned
),
base AS(
SELECT 
COUNT(Q4_customers) total_customers, 
COUNT(churned) non_repeat
FROM Q4_customers qc
LEFT JOIN churned c
	ON q4_customers = churned
)
SELECT 
	total_customers,
    non_repeat,
    ROUND(non_repeat/total_customers * 100.0,2) churn_rate
FROM base
;-- 91.77% of customers who experienced network issues and dissatisfied churned
WITH NIB_customers AS( 
SELECT 
	DISTINCT CASE WHEN ((s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade'))) 
			AND (attempt_number > 1 OR t.`status` LIKE 'failed') THEN s.user_id END user_id
FROM subs s
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages u 
	ON u.user_id = s.user_id
LEFT JOIN refunds r
	ON r.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'    
),
Not_affected AS(
SELECT DISTINCT s.user_id total, start_date, QUARTER(start_date) quarters, YEAR(start_date) years
FROM subs s
LEFT JOIN NIB_customers nc
	ON nc.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2026-03-31'
AND nc.user_id IS NULL 
),
Q4_na_customers AS(
SELECT DISTINCT total total_na
FROM not_affected n
LEFT JOIN subs s
	ON n.total = s.user_id
WHERE n.start_date BETWEEN '2025-10-01' AND '2025-12-31'
),
churned AS(
SELECT 
	DISTINCT rn.total churned,
    QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) quarters,
    YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) years
FROM not_affected rn
LEFT JOIN not_affected ad
	ON rn.total = ad.total
	AND QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) = ad.quarters
    AND YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) = ad.years
WHERE rn.start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND ad.total IS NULL
ORDER BY churned
),
base AS(
SELECT 
COUNT(total_na) total_customers, 
COUNT(churned) non_repeat
FROM Q4_na_customers qc
LEFT JOIN churned c
	ON total_na = churned
)
SELECT 
	total_customers,
    non_repeat,
    ROUND(non_repeat/total_customers * 100.0,2) churn_rate
FROM base;
-- 84.42% 

-- Total customers who experienced network issues and were dissatisfied had a churn rate of 91.77%
-- Those who didn't had a churn rate of 84.42%
-- A percentage point difference of 7.35



-- Economical constrain and dissatisfaction 6.3
-- Network issues and dissatisfaction 7.35
-- Network issues and lags/bugs 5.62


-- Therefore the underlying issues causing churn and revenue decline is linked to
-- Network issues
-- Economical constrain
-- Lags/bugs
-- Dissafaction




WITH customers AS( 
SELECT 
	DISTINCT s.user_id,
    QUARTER(start_date) quarters,
    start_date,
    YEAR(start_date) years
FROM subs s
WHERE start_date >= '2025-07-01'
AND start_date < '2026-04-01'
),
Q4_customers AS(
SELECT 
    DISTINCT user_id Q4_customers,
    Years,
    Quarters
FROM customers
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
),
churned AS(
SELECT 
	DISTINCT rn.user_id churned,
    QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) quarters,
    YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) years
FROM customers rn
LEFT JOIN customers ad
	ON rn.user_id = ad.user_id
	AND QUARTER(DATE_ADD(rn.start_date, INTERVAL 1 QUARTER)) = ad.quarters
    AND YEAR(DATE_ADD(rn.start_date, INTERVAL 1 YEAR)) = ad.years
WHERE rn.start_date BETWEEN '2025-10-01' AND '2025-12-31'
AND ad.user_id IS NULL
ORDER BY churned
),    
issues AS(
SELECT 
	DISTINCT churned,
    MAX(CASE WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN 1 ELSE 0 END)  dissatisfied,
	MAX(CASE WHEN (attempt_number > 1 OR t.`status` LIKE 'failed') THEN 1 ELSE 0 END) network_issues,
    MAX(CASE WHEN  (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN 1 ELSE 0 END) economic_constrain,
    MAX(CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN 1 ELSE 0 END) lags
FROM churned c
LEFT JOIN subs s
	ON s.user_id = churned
LEFT JOIN transactions1 t
	ON t.user_id = s.user_id
LEFT JOIN payment_attempts1 p
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages u 
	ON u.user_id = s.user_id
LEFT JOIN refunds r
	ON r.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
GROUP BY churned
),
Total AS(
SELECT *,
(dissatisfied + network_issues + economic_constrain + lags) total
FROM issues
),
segmenting AS(
SELECT 
	COUNT(churned) count,
    total
FROM total
GROUP BY total
ORDER BY total
),
-- 5 users with 0 issues churned
-- 113 users with 1 issue churned
-- 213 users with 2 issues churned
-- 454 users with 3 issues churned
-- 598 users with 4 issues churned

-- Implication: The more setbacks a customer faced, the more likely they were to churn.
single_churn AS(
SELECT churned,
		CASE WHEN network_issues = 0 AND dissatisfied = 0 AND economic_constrain = 0 AND lags = 1 THEN 'lags'
        WHEN network_issues = 0 AND dissatisfied = 0 AND economic_constrain = 1 AND lags = 0 THEN 'economic_contrain'
        WHEN network_issues = 0 AND dissatisfied = 1 AND economic_constrain = 0 AND lags = 0 THEN 'dissatisfied'
        WHEN network_issues = 1 AND dissatisfied = 0 AND economic_constrain = 0 AND lags = 0 THEN 'network_issues'
        ELSE NULL 
        END issue
FROM total
WHERE total = 1
)
SELECT 
	COUNT(churned) count,
    issue
FROM single_churn
GROUP BY issue
-- Most users who churned for one reason churned because of lags and bugs
;



-- Most common bugs/lags
WITH bug_findings AS(
SELECT 
	DISTINCT s.user_id,
	MAX(CASE WHEN attempt_number > 1 THEN 1 ELSE 0 END) multiple_attempts,
    MAX(CASE WHEN attempt_status IN ('Failed', 'Timeout') THEN 1 ELSE 0 END) broken_payments, 
    MAX(CASE WHEN minutes_used > 120 THEN 1 ELSE 0 END) platform_lags
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date BETWEEN '2025-10-01' AND '2025-12-31'
GROUP BY s.user_id
),
cases AS(
SELECT *,
	CASE WHEN multiple_attempts = 1 AND broken_payments = 1 AND platform_lags = 1 THEN 'All 3'
    WHEN multiple_attempts = 1 AND broken_payments = 1 AND platform_lags = 0 THEN 'multiple_attempts and broken_payments'
    WHEN multiple_attempts = 1 AND broken_payments = 0 AND platform_lags = 1 THEN 'multiple_attempts and platform_lags'
    WHEN multiple_attempts = 0 AND broken_payments = 1 AND platform_lags = 1 THEN 'broken_payments and platform_lags'
    WHEN multiple_attempts = 1 AND broken_payments = 0 AND platform_lags = 0 THEN 'multiple_attempts'
    WHEN multiple_attempts = 0 AND broken_payments = 1 AND platform_lags = 0 THEN 'broken_payments'
    WHEN multiple_attempts = 0 AND broken_payments = 0 AND platform_lags = 1 THEN 'platform_lags'
    ELSE NULL 
    END cases
FROM bug_findings
WHERE (multiple_attempts + broken_payments + platform_lags) != 0
ORDER BY user_id
)
SELECT
	COUNT(user_id) count,
    cases
FROM cases
GROUP BY cases
ORDER BY count DESC
;
-- Platform lags is the most common issue amongst users with bugs




WITH issues AS(
SELECT 
	COUNT(DISTINCT s.user_id) total_customers,
    COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN s.user_id END) users_wbugs,
    COUNT(DISTINCT CASE WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN s.user_id END)  dissatisfied,
	COUNT(DISTINCT CASE WHEN (attempt_number > 1 OR t.`status` LIKE 'failed') THEN s.user_id END) network_issues,
    COUNT(DISTINCT CASE WHEN  (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN s.user_id END) economic_constrain,
	COUNT(CASE WHEN (attempt_number > 1 OR attempt_status IN ('Failed', 'Timeout') OR minutes_used > 120) THEN 'buds and lags'
    WHEN (s.`status` LIKE 'cancelled' OR transaction_type IN ('downgrade', 'upgrade')) THEN 'dissatisified'
	WHEN (attempt_number > 1 OR t.`status` LIKE 'failed') THEN 'network issues'
	WHEN  (s.`status` IN ('Paused', 'Failed') OR transaction_type LIKE 'Downgrade') THEN 'economic_constrain'
    END) issues
FROM subs s
LEFT JOIN users1 u
	ON u.user_id = s.user_id
LEFT JOIN transactions1 t
	ON t.subscription_id = s.subscription_id
LEFT JOIN payment_attempts1 p 
	ON p.transaction_id = t.transaction_id
LEFT JOIN usages us
	ON us.user_id = s.user_id
WHERE start_date >= '2025-10-01'
AND start_date < '2026-01-01'
)
SELECT *,
total_customers,
issues

FROM Issues
;

-- I'm trying to have total number of customers on one side, issues on the other side
-- That's  1653, 1607, 1340, 1059, 957 on one row, then total_customers, bugs, network, ec, and dissatisfied on another



