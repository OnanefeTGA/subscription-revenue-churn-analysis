# Subscription Platform Revenue & Churn Analysis (MySQL + Power BI)

**Business question:** The subscription platform is experiencing an underlying revenue decline. Find out the cause and whether customers are being retained adequately. Identify the issues and quantify them.

## Situation
Revenue fell **5.75% (₦2,176,508.22)** in Q4 2025 to ₦35.65M. The decline was driven mainly by lower average spend per customer, starting in October 2025.

## Complication: a leaky bucket
| Q4 2025 | Value |
|---|---|
| Opening customers | 285 |
| New sign-ups | 1,368 |
| Total customers | 1,653 |
| Churned | 1,383 |
| **Churn rate** | **83.67%** |
| **Acquisition rate** | **82.76%** |

Customers are being lost about as fast as they are gained. This is a retention problem, not an acquisition problem.

### Customer funnel (all time)
Sign-ups 10.00K → explorers 9.94K → transactions 9.65K → successful transactions 9.22K → subscriptions 6.97K → active subscriptions 4.81K. 1.04K users received refunds; 0.22K requested them.

## What drives churn
Each issue was defined from the data, then the churn rate of customers who had it was compared with those who did not:

| Issue combination | Churn (affected) | Churn (not affected) | Difference |
|---|---|---|---|
| Network issues + dissatisfaction | 91.77% | 84.42% | **+7.35 pp** |
| Economic constraint + dissatisfaction | 89.72% | 83.42% | **+6.30 pp** |
| Network issues + bugs/lags | 89.57% | 83.95% | **+5.62 pp** |
| Misinformed at sign-up + dissatisfaction | 69.23% | 83.84% | -14.61 pp (not a driver) |

**The more issues a customer hit, the more likely they were to churn.** Of the customers who churned, 5 had no issues, 113 had one, 213 had two, 454 had three and 598 had all four. Among single-issue churners, bugs and lags were the most common cause, and platform lag was the most common bug.

### Where it is concentrated
- **Regions:** Jos, Ilorin and Kano had the steepest falls in spend per customer; Ibadan, Abuja and Enugu were the only regions where it rose.
- **Device and version:** iOS users, especially on app version 4.2.1; version 4.1.0 was the only one where spend per customer rose.
- **Plan:** the Standard tier saw the largest fall in spend and the most dissatisfaction.
- **Region-specific causes:** network issues in Kano and Jos; economic constraint in Ilorin.

## Recommendations
- **Engineering:** ship an update for iOS app version 4.2.1 that targets the performance bottlenecks behind the lags, prioritising heavy users.
- **Growth & marketing:** shift acquisition spend towards more stable, less economically pressured regions such as Abuja and Enugu, to acquire customers who stay longer.
- **Product & monetisation:** add in-app tutorials and a clear tier breakdown to fix how customers see the value of the Standard tier.

The full write-up is in [Subscription Report.docx](Subscription%20Report.docx).

## Dashboards
### Revenue
![Revenue dashboard](photo_5776205876518653944_y.jpg)

### Customer retention & funnel
![Customer retention and funnel dashboard](photo_5776205876518653942_y.jpg)

## Approach
1. **Cleaning (MySQL):** standardised text, staged the raw tables, removed duplicates with `ROW_NUMBER()`, converted dates, made amounts positive and filled blank emails.
2. **Revenue breakdown:** quarterly customers and average spend, to find what drove the decline.
3. **Segment drill-downs:** region, plan tier, billing cycle, acquisition channel, device and app version, Q3 vs Q4 2025.
4. **Retention:** opening customers, new sign-ups and churn for Q4 2025.
5. **Hypothesis tests:** network issues, economic constraint, bugs and lags, plan dissatisfaction, poor conversion and misinformed sign-ups, then how they combine and how they affect churn.

## Files
| File | What it is |
|---|---|
| [Subscription_cleaning.sql](Subscription_cleaning.sql) | Data cleaning script |
| [Analysis.sql](Analysis.sql) | Revenue, segment, churn and hypothesis analysis |
| [Customer funnel.pbix](Customer%20funnel.pbix) | Power BI report file |
| [Subscription Report.docx](Subscription%20Report.docx) | Written report: situation, complication, resolution |

## Tools
MySQL · Power BI · Microsoft Word
