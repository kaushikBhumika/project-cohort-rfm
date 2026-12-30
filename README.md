# Customer Retention Analysis: Cohort & RFM (SQL)

## Business Question

Is Olist's e-commerce business retaining customers, and which customers are worth re-engaging? This project answers both with SQL, using cohort analysis (do customers come back?) and RFM segmentation (who should marketing focus on?).

## Data Source

[Olist Brazilian E-Commerce Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle): about 100,000 orders across the customers, orders, order items and products tables, from September 2016 to October 2018. Delivered orders in this analysis run through August 2018.

## Tools Used

PostgreSQL 18, pgAdmin, Excel (pivot table and heatmap)

## Method

- Loaded the dataset into PostgreSQL (4 tables: `customers`, `orders`, `order_items`, `products`)
- Wrote layered SQL with CTEs, joins, window functions (`NTILE`, `FIRST_VALUE`) and `CASE WHEN`:
  1. **Cohort analysis:** tracks what % of customers order again in the months after their first purchase
  2. **RFM segmentation:** scores customers on Recency, Frequency and Monetary value and groups them into segments
- Visualized cohort retention as a heatmap in Excel (pivot table + conditional formatting)

**Key data-quality note:** Olist assigns a new `customer_id` to every order, while `customer_unique_id` is the real, persistent customer identifier. All analysis uses `customer_unique_id`. Using `customer_id` would make every repeat buyer look like a new customer and push measured retention close to zero.

## Definitions

- **Orders counted:** only `order_status = 'delivered'`. Cohort and RFM use the same filter, so both cover the same 93,358 customers (the full data has 95,420 customers, and about 2,000 of them have no delivered order).
- **Customer:** `customer_unique_id`. Olist creates a new `customer_id` for every order, so using it would make every repeat buyer look like a new customer.
- **Monetary:** sum of item `price` (freight not included).
- **Recency:** measured against the dataset's end date (Aug 2018), not today.
- **Recent:** last delivered order on or after 23 Jan 2018 (R score 3-4, top 50%).
- **High-spend:** total spend above about R$ 90 (M score 3-4, top 50%).
- **Recency and Monetary scores:** `NTILE(4)` quartiles, where 4 is best (most recent, highest spend).
- **Frequency score:** 1 order = 1, 2 orders = 2, 3+ orders = 3.
- **Repeater:** customer with 2 or more delivered orders.
- **Cohort size filter:** cohorts with fewer than 200 customers are excluded (Sep and Dec 2016, 1 customer each), because their retention % would only be 0% or 100%.
- **Empty heatmap cells:** a missing cell means either nobody returned that month, or that month falls after the dataset ends. Recent cohorts have had less time to return.

---

## Finding 1: Cohort Analysis. Retention Drops Off Almost Immediately

Retention after the first purchase month is extremely low. In the January 2017 cohort, 717 customers made their first purchase and only 2 (about 0.3%) ordered again the next month. The pattern holds in every cohort: retention after month 0 stayed below 1%, and month-1 retention ranged only from 0.18% (Feb 2017) to 0.72% (Oct 2017). Even the November 2017 cohort, the largest at 7,060 customers, retained only 0.57% in month 1, so a big sales month brought more buyers but not more repeat buyers.

![Cohort Retention Heatmap](output/cohort_retention_heatmap.PNG)
*Retention % by cohort and months since first purchase. Month 0 (always 100%) is excluded from the color scale so differences between later months are visible. Empty cells in the lower right mean the dataset ends before that month.*

**Why it matters:** Retaining existing customers is usually cheaper than acquiring new ones through ads and discounts. A near-total drop-off this early suggests Olist's growth depends on constantly acquiring new buyers rather than building a repeat customer base, which makes the business more expensive to sustain.

**Recommendation:** Test re-engagement campaigns (coupons or "come back" emails) shortly after a customer's first purchase, since customers almost never return on their own. The exact timing should be tested, because monthly cohorts cannot show when within the first month customers are lost.

**Limitations:**
- Cohorts are monthly, so the analysis cannot show *when* inside a month customers drop off.
- The most recent cohorts (mid-2018) had little time to return, so their later months are empty.
- Oct 2016 is a small cohort (262 customers), so its percentages should be read with caution.

---

## Finding 2: RFM Analysis. Almost Everyone Is a One-Time Buyer

Only about 3% of customers (2,801 of 93,358) ordered more than once. Because of this, the one-time buyers were split by recency and spend to find out who is worth winning back.

| Segment | Rule | Customers | Avg spend (R$) | Avg orders |
|---|---|---|---|---|
| One-time, Other | 1 order, mixed recency/spend | 44,890 | 138.70 | 1.00 |
| One-time, Dormant | 1 order, not recent and low-spend | 23,377 | 47.22 | 1.00 |
| One-time, Warm | 1 order, recent and high-spend | 22,290 | 231.63 | 1.00 |
| Loyal Repeaters | 2+ orders, recent | 1,543 | 264.28 | 2.14 |
| Lapsed Repeaters | 2+ orders, not recent | 1,258 | 254.87 | 2.08 |

**Key finding:** About 97% of customers (90,557 of 93,358) bought only once, so the real question is which of them are worth winning back. The strongest group is the 22,290 "Warm" one-time buyers (recent, above-median spend): there are about 8 times more of them than all repeaters (2,801), and they spend almost as much per customer (R$ 232 vs R$ 255-264). The 23,377 "Dormant" buyers are the weakest target: their last order is old and their average spend is only R$ 47. Together with the cohort result, this points to the same problem from two angles: very few first-time buyers come back.

**Why it matters:** Marketing budget is limited. Segmenting one-time buyers shows where effort is most likely to pay off. Converting even a small share of the Warm group would meaningfully grow the repeat customer base.

**Recommendation:** Focus re-engagement offers on the Warm segment first. Spend little on the Dormant segment (not recent, average spend R$ 47). Treat the 2,801 repeaters as a separate loyalty group.

**Limitations:**
- Recent and high-spend are defined relative to the dataset (above median), not by a business rule.
- Customers near a cutoff (for example R$ 89 vs R$ 91) land in different segments despite being similar.

### What I fixed: the NTILE problem

My first version scored Frequency with `NTILE(4)`. Since about 97% of customers have exactly one order, `NTILE` was forced to split identical values into different score groups, so many one-time buyers got high frequency scores and the "best" segment was mostly one-time buyers. I fixed it by scoring Frequency with a fixed rule (1 / 2 / 3+ orders), keeping quartiles for Recency and Monetary, and re-running the analysis. A sanity check confirms the fix: every one-time segment has an average of exactly 1.00 orders.

---

## Possible Next Steps

- Measure the days between a customer's first and second order to choose the timing of re-engagement offers from data
- Compare repeat buyers by product category, state and first-order review score

## Repository Structure

```
├── README.md
├── sql/
│   ├── 01_data_exploration.sql   -- data quality checks
│   ├── 02_cohort_analysis.sql    -- cohort retention query
│   └── 03_rfm_analysis.sql       -- RFM scoring & segmentation query
└── output/
    └── cohort_retention_heatmap.PNG
```

## How to Run This Yourself

1. Download the [Olist dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) from Kaggle
2. Set up a PostgreSQL database and import the CSVs into `customers`, `orders`, `order_items` and `products` tables
3. Run the SQL scripts in `sql/` in numbered order
