# Customer Retention Analysis: Cohort & RFM (SQL)

## Business Question

Is Olist's e-commerce business retaining customers, and which customers are actually the most valuable? This project uses cohort analysis and RFM (Recency, Frequency, Monetary) segmentation to answer both questions using pure SQL.

## Data Source

[Olist Brazilian E-Commerce Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle) — ~100,000 orders across customers, orders, order items, and products tables, spanning September 2016 to October 2018.

## Tools Used

PostgreSQL, pgAdmin, Excel (for pivot table visualization)

## Method

- Loaded the Olist dataset into a relational PostgreSQL database (4 tables: customers, orders, order_items, products)
- Wrote layered SQL queries using CTEs (Common Table Expressions), joins, window functions (`NTILE`), and `CASE WHEN` logic to build two analyses:
  1. **Cohort analysis** — tracks how many customers return in the months following their first purchase
  2. **RFM analysis** — scores and segments customers by Recency, Frequency, and Monetary value
- Visualized cohort retention as a heatmap in Excel (Pivot Table + conditional formatting)

**Key data-quality note:** Olist assigns a new `customer_id` per order, while `customer_unique_id` is the real, persistent customer identifier. All analysis in this project uses `customer_unique_id` to correctly track repeat customers — using `customer_id` instead would have made every order look like a new customer.

---

## Finding 1: Cohort Analysis — Retention Drops Off Almost Immediately

There is a steep drop-off from the first purchase month to the following month. For example, in January 2017, 764 customers made their first purchase, but only 3 returned the next month — a drop-off of 99.6%. This pattern holds across other cohorts too: repeat purchases stay below roughly 1% for the rest of the two-year period covered by the data.

**Why it matters:** Retaining existing customers is cheaper than acquiring new ones through ads and discounts. A near-total drop-off this early suggests Olist's growth is likely dependent on constantly acquiring new buyers rather than building a loyal, repeat customer base — making the business more fragile and more expensive to sustain over time.

**Recommendation:** Run targeted discount coupons and "come back" emails within 1-2 weeks after a customer's first purchase, since that's the specific window where nearly all customers are being lost. A broad, ongoing loyalty program is less urgent than fixing this specific, immediate drop-off first.

![Cohort Retention Heatmap](output/cohort_retention_heatmap.png)
*(Green = high customer counts in month 0; the near-total shift to yellow/red by month 1 visualizes the drop-off)*

---

## Finding 2: RFM Analysis — Even "Best" Customers Are Mostly One-Time Buyers

RFM segmentation shows that fewer than 3% of all customers (2,913 out of 95,420) are genuine repeat buyers — the rest have only ever placed one order. Even the "Champions" segment, meant to represent the most loyal customers, is actually 94% one-time buyers who spent well on a single order and bought recently, not customers who repeatedly return. This pattern holds across every segment — even "Lost" customers show 0 repeat buyers.

**Why it matters:** Taking the "Champions" label at face value could lead to investing loyalty rewards in a group unlikely to buy again, wasting marketing budget instead of focusing on the small number of customers who've already proven they return. This finding reinforces the cohort analysis result — both analyses show, from different angles, that Olist's core challenge is retention, not acquisition or one-time order value.

**Recommendation:** Treat the ~2,913 genuine repeat buyers as a distinct, high-priority loyalty segment, separate from the broader (and less meaningful) "Champions" label — since they are the customers who have already proven they'll come back.

**A technical limitation worth noting:** `NTILE` forces Frequency into 4 equal-sized groups even when almost every customer shares the same value (frequency = 1). With so many tied values, `NTILE` has no choice but to arbitrarily split one-time buyers across multiple score groups — which is why many one-time buyers ended up with high frequency scores despite never repeating. A simpler rule (`CASE WHEN frequency = 1 THEN 'One-time' ELSE 'Repeat' END`) would be more accurate than quartiles for this specific dimension, given how few repeat customers exist in this dataset. This was confirmed with a follow-up validation query (see `sql/03_rfm_analysis.sql`) breaking down each segment by one-time vs. repeat buyers.

---

## Repository Structure

```
├── README.md
├── sql/
│   ├── 01_data_exploration.sql   -- data quality checks
│   ├── 02_cohort_analysis.sql    -- cohort retention query
│   └── 03_rfm_analysis.sql       -- RFM scoring & segmentation query
└── output/
    └── cohort_retention_heatmap.png
```

## How to Run This Yourself

1. Download the [Olist dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) from Kaggle
2. Set up a PostgreSQL database and import the CSVs into `customers`, `orders`, `order_items`, and `products` tables
3. Run the SQL scripts in `sql/` in numbered order
