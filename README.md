# Customer Value Segmentation using RFM (Lending / NBFC)

An analysis that groups lending customers by value using **RFM (Recency, Frequency, Monetary)**, so each group can get the right service, offer and channel. Built with **PostgreSQL, SQL and Power BI**.

## Problem

A small group of customers brings in most of the loan value, but every customer gets the same service, offers and attention. The company has no data-based way to find its best customers or to notice when they become inactive.

## Objective

- Measure customer value from loan and repayment data
- Group customers into **Platinum, Gold, Silver and At Risk**
- Identify early signs of inactivity
- Suggest an offer and a channel for each segment
- Present the results in a Power BI dashboard

## Approach

1. **Database design:** 6 tables in a star schema in PostgreSQL
2. **Data:** a synthetic lending dataset (about 10,800 rows)
3. **RFM in SQL:**
   - **Recency:** days since the last repayment (counted from a fixed date, 31 Oct 2026)
   - **Frequency:** number of loans taken
   - **Monetary:** total loan amount
   - Each part is scored from 1 to 5 with `NTILE(5)`, then added into a total score
4. **Segmentation:** total score 13-15 = Platinum, 10-12 = Gold, 7-9 = Silver, 3-6 = At Risk
5. **Dashboard:** 4 Power BI pages (Overview, Loans and Repayments, Retention and Risk, Action List)
6. **Action plan:** each segment is matched with offers and channels from the campaign table

## Data model

![Data model](screenshots/erd.png)

| Table | What it holds |
|---|---|
| `customers` | Customer details: name, age, city, income, registration date |
| `product` | Loan products (personal loans and consumer durable loans) |
| `date_table` | Calendar: month, quarter, year |
| `campaign` | Offers, channels and the target segment |
| `loans` | Each loan: customer, product, amount, rate, tenure, status |
| `repayments` | Each EMI: due date, payment date, amount paid, overdue days, status |

## Key findings

| Segment | Customers | Share of loan value | Avg days inactive | EMIs not on time |
|---|---|---|---|---|
| Platinum | 102 | 60% | 13 | 10% |
| Gold | 124 | 26% | 115 | 28% |
| Silver | 120 | 10% | 332 | 31% |
| At Risk | 134 | 3% | 548 | 28% |

- About 21% of customers (Platinum) hold 60% of the loan value. Platinum and Gold together hold 86%.
- Platinum customers are the most recently active and pay on time most often.
- At Risk customers have been inactive for about 548 days on average. Their loans are mostly small and closed, so they hold only 3% of the value.
- Overall, 78% of EMIs are paid on time, and 10 of 655 loans have defaulted.

## Recommendations

| Segment | Action | Channels |
|---|---|---|
| Platinum | Dedicated relationship manager, priority support, pre-approved top-up loan | Call, SMS, app |
| Gold | Rate reduction on the next loan, processing fee waiver, cashback for on-time EMIs | Email, SMS, app, WhatsApp |
| Silver | Higher limit after 12 good EMIs, no-cost EMI offers | Email, SMS |
| At Risk | EMI reminder, personal call with flexible due date, tenure extension | WhatsApp, SMS, call |

## Dashboard

**1. Overview**
![Overview](screenshots/dashboard_1_overview.png)

**2. Loans and Repayments**
![Loans and Repayments](screenshots/dashboard_2_loans_repayments.png)

**3. Retention and Risk**
![Retention and Risk](screenshots/dashboard_3_retention_risk.png)

**4. Action List**
![Action List](screenshots/dashboard_4_action_list.png)

## Project files

```
sql/
  01_create_tables.sql   Creates the 6 tables
  02_sample_data.sql     Loads the synthetic data
  03_rfm_queries.sql     RFM scoring, segmentation and analysis queries
screenshots/             ER diagram and dashboard images
docs/                    Project report and presentation
```

## How to run

1. Create a PostgreSQL database.
2. Run `sql/01_create_tables.sql`, then `sql/02_sample_data.sql`, then `sql/03_rfm_queries.sql`.
3. In Power BI, connect to the database and load the tables, including `customer_segments`.

## Limitations

- **The data is synthetic.** It was created for this project and contains no real customer data. The results show how the method works. They are not findings about a real company.
- There is no competitor or customer-exit data. The project identifies signs of inactivity. It does not predict churn.
- Monetary is based on loan amount, not on profit or interest earned.
- `NTILE` splits customers with equal values by row order. Many customers have exactly one loan, so a rule-based frequency score would be fairer. This is a planned improvement.
- The segment score bands are project-defined and can be tuned.

## Next steps

- Test the method on real portfolio data, with permission
- Add interest income as a profit measure
- Use a rule-based frequency score
- Track whether offers work, for example the share of At Risk customers who take a new loan after contact

## Author

Anitha S

