SELECT *
FROM dataset_summary;

SELECT *
FROM users_messy;

SELECT *
FROM plans;

SELECT *
FROM subscriptions_messy;

SELECT *
FROM transactions_messy;

SELECT *
FROM payment_attempts_messy;

SELECT *
FROM usage_messy;

SELECT *
FROM refunds_messy;


-- Data cleaning 
-- 1. Standization 
-- 2. Stage tables
-- 3. Deduplication
-- 4. Data types 
-- 5. Null values and drop columns


-- 1. Standizations
SELECT *
FROM users_messy;

UPDATE users_messy
SET region = TRIM(CONCAT(
			UPPER(LEFT(region,1)),
			LOWER(SUBSTRING(region, 2))
			)),
     app_version = REPLACE((app_version),'v','');
     
     
SELECT *
FROM usage_messy;

SELECT *
FROM transactions_messy;

SELECT *
FROM subscriptions_messy;

SELECT *
FROM refunds_messy;

SELECT *
FROM users_messy;

SELECT *
FROM plans;

SELECT distinct failure_reason
FROM payment_attempts_messy;



-- 2. Table staging

CREATE TABLE users AS
SELECT *
FROM users_messy;

CREATE TABLE usages AS
SELECT *
FROM usage_messy;

CREATE TABLE transactions AS
SELECT *
FROM transactions_messy;

CREATE TABLE subscriptions AS
SELECT *
FROM subscriptions_messy;

CREATE TABLE refunds AS
SELECT *
FROM refunds_messy;

CREATE TABLE payment_attempts AS
SELECT *
FROM payment_attempts_messy;

SELECT *
FROM payment_attempts;
-- After staged tables where created, the original tables where dropped to avoid cluster and mishaps.



-- 3. Deduplication
CREATE TABLE `users1` (
  `user_id` text,
  `email` text,
  `region` text,
  `signup_date` text,
  `device_type` text,
  `app_version` text,
  `acquisition_channel` text,
  `preferred_tier` text, 
  `row_num` int
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO users1
SELECT *, ROW_NUMBER() OVER(PARTITION BY user_id, email, region, signup_date, device_type, app_version, acquisition_channel, preferred_tier) row_num
FROM users;

DELETE
FROM users1
WHERE row_num > 1;

ALTER TABLE users1
DROP COLUMN row_num;


CREATE TABLE `transactions1` (
  `transaction_id` text,
  `subscription_id` text,
  `user_id` text,
  `plan_id` text,
  `transaction_date` text,
  `amount` double DEFAULT NULL,
  `payment_method` text,
  `payment_gateway` text,
  `status` text,
  `transaction_type` text,
  `row_num` int
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO transactions1
SELECT *, ROW_NUMBER() OVER(PARTITION BY transaction_id, subscription_id, user_id, plan_id, transaction_date, amount, payment_method, payment_gateway, `status`, transaction_type) row_num
FROM transactions;

DELETE
FROM transactions1
WHERE row_num > 1;

ALTER TABLE transactions1
DROP COLUMN row_num;


CREATE TABLE `subs` (
  `subscription_id` text,
  `user_id` text,
  `plan_id` text,
  `start_date` text,
  `end_date` text,
  `status` text,
  `row_num` int
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO subs
SELECT *, ROW_NUMBER() OVER(PARTITION BY subscription_id, user_id, plan_id, start_date, end_date, `status`) row_num
FROM subscriptions;

DELETE
FROM subs 
WHERE row_num > 1;

ALTER TABLE subs
DROP COLUMN row_num;


CREATE TABLE `payment_attempts1` (
  `attempt_id` text,
  `transaction_id` text,
  `attempt_number` int DEFAULT NULL,
  `gateway` text,
  `attempt_status` text,
  `failure_reason` text, 
  `row_num` int
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO payment_attempts1
SELECT *, ROW_NUMBER() OVER(PARTITION BY attempt_id, transaction_id, attempt_number, gateway, attempt_status, failure_reason) row_num
FROM payment_attempts;

DELETE
FROM payment_attempts1
WHERE row_num > 1;

ALTER TABLE payment_attempts1
DROP COLUMN row_num;
-- Deduplications concluded (duplicate tables were also dropped)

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
FROM usages;

SELECT *
FROM users1;




-- 4. Data types
UPDATE refunds
SET refund_date = STR_TO_DATE(refund_date, '%Y-%m-%d');

ALTER TABLE refunds
MODIFY COLUMN refund_date DATE;


SET SESSION sql_mode ='';
ALTER TABLE subs
ADD COLUMN temp DATE;
UPDATE subs
SET temp = STR_TO_DATE(start_date, '%Y-%m-%d');
ALTER TABLE subs
DROP COLUMN start_date;
ALTER TABLE subs
RENAME COLUMN temp TO start_date;

UPDATE subs
SET end_date = STR_TO_DATE(end_date, '%Y-%m-%d');

ALTER TABLE subs
MODIFY COLUMN end_date DATE;

ALTER TABLE subs
MODIFY COLUMN start_date DATE AFTER plan_id;


UPDATE transactions1
SET transaction_date = STR_TO_DATE(transaction_date, '%Y-%m-%d');

ALTER TABLE transactions1
MODIFY COLUMN transaction_date DATE;


UPDATE usages
SET event_date = STR_TO_DATE(event_date, '%Y-%m-%d');

ALTER TABLE usages
MODIFY COLUMN event_date DATE;


UPDATE users1
SET signup_date = STR_TO_DATE(signup_date, '%Y-%m-%d');

ALTER TABLE users1
MODIFY COLUMN signup_date DATE;



-- 5. Drop null values and drop irrelevant columns
 
SELECT *
FROM payment_attempts1;

SELECT *
FROM plans;

SELECT *
FROM refunds;

DELETE
FROM subs
WHERE user_id =  'user_id';

SELECT *
FROM subs
WHERE user_id = 'U001044';

SELECT *
FROM transactions1
WHERE user_id = 'U001044' ;

UPDATE transactions1
SET amount = ABS(amount);

SELECT *
FROM usages;

SELECT *
FROM users1;

UPDATE users1
SET email = CASE WHEN email = ''
				THEN 'UNKNOWN'
                ELSE NULL
                END
WHERE email = '';






