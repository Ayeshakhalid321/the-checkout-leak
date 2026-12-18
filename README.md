# The Checkout Leak
### A Pakistani e-commerce company lost more than half of its order value. Cash on delivery wasn't the main cause.

**Ayesha Khalid** · Data / BI Analyst 
SQL (BigQuery) · Python (pandas, scikit-learn) · Power BI

---

![The Checkout Leak dashboard](page1_the_leak.png)
*Power BI dashboard, page 1: The Leak ([download the .pbix](the-checkout-leak.pbix))*

## TL;DR

I analysed **584,524 order lines** from one of Pakistan's largest online marketplaces (Jul 2016 – Aug 2018).

> **Customers ordered PKR 4.99 billion. About PKR 2.91 billion (58%) never became revenue,**
> even after removing customers who failed at checkout and succeeded on a later try.

I started this project expecting **cash on delivery (COD)** to be the villain. It's the usual assumption about a cash-heavy market. The data said otherwise:

- **COD leaked the least of all the major payment methods (47.6%).** Card, bank and wallet payments leaked **75–87%**.
- **The leak sits in expensive orders.** A cancelled order averaged **~PKR 19,600**, against **~PKR 7,900** for a kept one.
- **One category drives over half of it.** Mobiles & Tablets alone leaked **PKR 1.83 bn**, more than half of all lost value.
- **The busiest month leaked the least.** Blessed Friday 2017 (Nov) had the most orders in the dataset and the lowest leak rate (54.8%).

- **The checkout is where it breaks.** More than half of card and wallet cancellations were followed by the same customer trying to buy the same product again within 2 days. They wanted it, and the payment step failed them.

- **The leak loses customers, not just orders.** 1 in 3 customers (35,205) never got a single order through, after trying to spend PKR 1.11 bn. That's a third of the entire leak.
- **Fewer and fewer customers come back.** The share of new customers who bought again within 90 days fell from 23–35% in 2016 to 13.6% by March 2018.

- **Deep-discount events work; Ramadan doesn't.** Blessed Friday sold 5× more per day with the lowest leak (57%) and the deepest discounts. Ramadan brought big phone orders, few discounts and the highest leak (75.6%).

- **Risky orders can be spotted at checkout.** A model tested on 6 unseen months flags the riskiest 10% of orders, and 95% of them really were lost. Those orders hold PKR 575 million, almost half of all lost value in that period.

> 📄 **[Read the 2-page CEO memo](CEO_memo.md)**: the findings and three recommendations, written for a decision-maker.

---

## 1. The business problem

An online order isn't revenue until it's delivered and stays delivered. Every order that's cancelled or refunded has already used stock, warehouse time, packaging, payment fees and often a courier trip.

So the CEO's real question isn't *"how much did we sell?"*. It's:

> **"How much of what customers ordered did we actually keep, where is the rest leaking, and what should we fix first?"**

| # | Question | Method |
|---|---|---|
| 1 | **The leak:** how much value is lost, and where? | SQL |
| 2 | **Who's worth keeping:** which customers drive kept revenue? | SQL + Python (RFM, cohorts) |
| 3 | **Do campaigns work?** Do Blessed Friday and Ramadan bring loyal buyers or one-time bargain hunters? | SQL |
| 4 | **Predict it:** can we flag risky orders before dispatch, and what's that worth in PKR? | Python (ML) |
| 5 | **Tell it:** 3-page dashboard + 2-page CEO memo with 3 recommendations | Power BI |

---

## 2. The data

**Source:** [Pakistan's Largest E-Commerce Dataset](https://www.kaggle.com/datasets/zusmani/pakistans-largest-ecommerce-dataset) (Kaggle, Zeeshan-ul-hassan Usmani)

| Metric | Value |
|---|---|
| Order lines (rows) | 584,524 |
| Unique orders | 408,782 |
| Unique customers | 115,326 |
| Period | 1 Jul 2016 – 28 Aug 2018 (~26 months) |
| Total order value | ~PKR 4.99 billion |

**One row is one product inside an order, not one order.** An order with a phone and a cover appears as two rows with the same order number (`increment_id`). Counting rows as orders would overstate volume by about 43%. So every order count here uses `COUNT(DISTINCT increment_id)`.

---

## 3. How I built it

```
Kaggle  ──▶  Google Colab  ──▶  BigQuery  ──▶  Power BI
(source)     (clean + load)     (SQL analysis)  (dashboard)
```

I did all of this on a low-spec tablet, so nothing heavy runs locally:

- **Colab** downloads the data on Google's servers, using a Kaggle API token kept in Colab Secrets (never in the code).
- **pandas** cleans it and fixes data types, then loads it into **BigQuery** as `orders_raw`. That's the untouched copy.
- All analysis runs in **SQL** on a cleaned view, `orders_clean`. Every query is a `.sql` file in this repo, numbered in the order it was written.

---

## 4. Data cleaning: what I found and what I decided

| Issue found | Evidence | Decision |
|---|---|---|
| 5 empty columns (`Unnamed: 21–25`) | All blank | Dropped |
| Large block of fully empty rows at the end of the file | `dropna(how="all")` | Dropped |
| Column names with spaces and symbols (`" MV "`, `Customer Since`, `M-Y`) | Awkward in SQL | Standardised to `snake_case` |
| Money stored as text with commas (`"1,950"`) | `mv` column | Commas removed, converted to numbers |
| Dates in US format (`7/1/2016`) | Would misread 1 July as 7 Jan | Parsed explicitly as month/day/year |
| Kaggle page says data starts **Mar 2016** | First `created_at` is **1 Jul 2016** | Trusted the data and noted the gap |
| 1 row with `bi_status = "#REF!"` | A broken Excel formula in the source | Excluded |
| 17 order statuses, incl. blank, `\N`, `holded` | `01_value_by_status` | Grouped into 3 outcomes (below) |
| ~7,800 orders with no category (`\N` / null) | `06_leak_by_category` | Kept and labelled; too small to change results |
| Internal entries in `payment_method` (`customercredit`, `productcredit`, `marketingexpense`, `financesettlement`) | `05_leak_by_payment_method` | Kept, but flagged as accounting entries rather than customer payments |

### Defining the leak

Rather than invent my own categories, I cross-checked `status` against the company's own BI labels (`bi_status`) in [`02_status_vs_bi_status`](./02_status_vs_bi_status.sql):

| BI label | Statuses inside | Meaning |
|---|---|---|
| **Gross** | canceled, pending, payment_review, processing, holded, fraud, blank… | Placed but never went through |
| **Net** | complete, closed | Fully succeeded |
| **Valid** | received, cod, paid, exchange, **order_refunded, refund** | Went through, but includes refunds |

The BI team counted refunds as "Valid". **I treat them as part of the leak.** A refunded order brings in no revenue, and the business has already paid to deliver it.

| Outcome | Statuses |
|---|---|
| 🟢 **Kept sale** | complete, closed, received, cod, paid, exchange |
| 🟠 **Refunded** | order_refunded, refund |
| 🔴 **Cancelled** | everything in Gross |

Keeping cancellations and refunds separate matters because **they need different fixes**. Cancellations are stopped *before* dispatch (checkout, confirmation). Refunds are stopped *after* (product quality, accurate listings).

---

## 5. Findings

### Chapter 1: The leak

#### 1.1 Two-thirds of order value never became revenue (`04_leak_overall`)

| Outcome | Orders | Value (PKR) | Share of value |
|---|---|---|---|
| 🔴 Cancelled | 148,806 | 2.91 bn | **58.4%** |
| 🟢 Kept sale | 206,817 | 1.63 bn | **32.7%** |
| 🟠 Refunded | 53,158 | 0.44 bn | **8.9%** |

Kept orders are **about half of all orders but only a third of the value**. A kept order averaged ~PKR 7,900, while a cancelled one averaged ~PKR 19,600. **The expensive orders are the ones that fall through.**

#### 1.2 Cash on delivery isn't the main problem (`05_leak_by_payment_method`)

| Payment method | Orders | Value (PKR) | Leak % | Avg per order |
|---|---|---|---|---|
| **COD** | **182,448** | 1.07 bn | **47.6%** | ~5,800 |
| Payaxis (card) | 67,912 | 1.14 bn | 77.6% | ~16,800 |
| Easypay | 60,278 | 0.92 bn | 76.0% | ~15,200 |
| Bank Alfalah | 16,912 | 0.69 bn | **86.6%** | ~40,700 |
| Easypay voucher | 27,505 | 0.56 bn | 42.7% | ~20,400 |
| Jazz voucher | 12,809 | 0.25 bn | 57.8% | ~19,700 |
| JazzCash wallet | 21,613 | 0.16 bn | 75.4% | ~7,500 |

Three things stand out:

1. **COD leaks the least of the major methods.** Card, bank and wallet orders leak 75–87%.
2. **COD's losses come mostly after delivery.** COD refunds (PKR 0.28 bn) are higher than COD cancellations (PKR 0.23 bn). COD orders usually go out, and the problem is returns.
3. **Vouchers leak far less than online payments**, even with similar order values (Easypay voucher 42.7% vs Easypay online 76.0%). With a voucher, the customer pays at a shop, *outside* the website checkout.

**Working hypothesis:** for card, bank and wallet payments, the order is created *before* payment is confirmed. When the payment fails or the customer abandons the payment page, the order is recorded as "canceled". Many of these "cancellations" may be **failed checkouts, not lost customers**.

> ⚠️ Payment method and order size overlap. Digital-payment orders are much more expensive (Bank Alfalah ~PKR 40,700 vs COD ~PKR 5,800). Chapter 4's model looks at both together; payment method still comes out as the strongest signal.

#### 1.3 Phones and electronics drive most of the leak (`06_leak_by_category`)

| Category | Order value (PKR) | Leaked (PKR) | Leak % |
|---|---|---|---|
| **Mobiles & Tablets** | **2.44 bn** | **1.83 bn** | **74.9%** |
| Appliances | 0.66 bn | 0.42 bn | 63.9% |
| Entertainment | 0.54 bn | 0.35 bn | 64.2% |
| Computing | 0.20 bn | 0.15 bn | 75.8% |
| Women's Fashion | 0.28 bn | 0.14 bn | 48.4% |
| Men's Fashion | 0.19 bn | 0.11 bn | 54.1% |
| Beauty & Grooming | 0.10 bn | 0.05 bn | 48.4% |
| Soghaat | 0.05 bn | 0.02 bn | 42.8% |
| Books | 0.003 bn | 0.001 bn | 39.4% |

- **Mobiles & Tablets is about half of all order value, and more than half of all leaked value.**
- **Mobiles, Appliances and Entertainment together account for ~77% of the leak.**
- Everyday categories (fashion, beauty, books) leak 40–54%.

**For the business, this means the problem is concentrated.** Fixing the checkout for high-value electronics goes after more than half of all leaked value.

#### 1.4 The leak over time (`07_leak_by_month`)

| Pattern | Evidence |
|---|---|
| **In a normal month, about 2 of every 3 rupees leak** | 22 of 26 months sit between 63% and 76% |
| **Big sale months leak *less*, in both years** | Nov 2016 (Blessed Friday): 55,450 orders, 63.5%. Nov 2017: 57,244 orders (biggest month), **54.8%** (lowest). Feb 2018: 56.4%. Mar 2018: 61.5% |
| **Ramadan doesn't follow that pattern** | May 2017: 72.5%. May 2018: 70.6%. Order volume roughly doubles, but the leak rate stays as high as a normal month |
| **The leak peaked in mid-2018** | Jun 2018: 82.6%. Jul 2018: **87.8%** |
| **…at the same time as order values jumped** | Avg order ~PKR 8,000 in mid-2017 → ~PKR 28,000 (Jun 2018) and ~PKR 35,000 (Jul 2018) |

Two takeaways for the business:
1. **Blessed Friday buyers keep their orders more than anyone else.** Whatever happens in those campaigns (deeper discounts, urgency, a different payment mix) is worth studying. That's Chapter 3.
2. **The mid-2018 spike fits the main pattern:** bigger baskets mean more leaked value. Before it goes in the memo, I'll check whether it's a real shift towards expensive phones or a few unusually large orders.

*Note: Aug 2018 is a partial month (data ends 28 Aug).*

#### 1.5 Most "cancelled" digital orders were customers trying again (`08_cancel_then_reorder`)

If a cancellation means the customer changed their mind, they shouldn't come back for the same product days later. So for every cancelled order, I checked whether the **same customer ordered the same product again within 2 days**.

| Payment method | Cancelled orders | Retried within 2 days | Retry % | Retry ended in a kept sale |
|---|---|---|---|---|
| Payaxis (card) | 44,851 | 25,683 | **57.3%** | 11,872 |
| Easypay | 39,032 | 22,280 | **57.1%** | 9,805 |
| JazzCash wallet | 11,439 | 6,670 | **58.3%** | 4,181 |
| Bank Alfalah | 12,384 | 5,778 | 46.7% | 2,002 |
| Easypay voucher | 10,493 | 3,978 | 37.9% | 1,454 |
| **COD** | 14,404 | 4,765 | **33.1%** | 2,507 |

- **More than half of card and wallet cancellations were followed by a retry**, against a third for COD. These customers still wanted the product.
- **Many retries failed again.** For Payaxis, 25,683 retries led to only 11,872 kept sales. Customers tried, failed and tried again, which points to a checkout that fails repeatedly.
- Across the five main digital methods, **~56%** of cancellations were retried, and only **~1 in 4** ended in a kept sale.

**This changes the diagnosis from "customers walk away" to "the payment step lets them down".** It also means the raw leak figure (PKR 3.35 bn: cancellations + refunds) counts some sales more than once: one phone can appear as three "cancelled" attempts before the fourth goes through.

#### 1.6 The real size of the leak (`09_true_leak`)

To remove the double counting, I split every cancelled product into two groups. If the same customer bought the same product successfully within 2 days, it was **recovered**. If not, it was **truly lost**.

| Cancelled value | Orders* | Value (PKR) | Share of cancelled value |
|---|---|---|---|
| Recovered by a later kept order | 34,996 | 0.45 bn | 15% |
| **Truly lost** | **117,339** | **2.47 bn** | **85%** |

*\*An order with several products can fall in both groups, so these add up to slightly more than 148,806.*

**The corrected headline:**

| | PKR | Share of order value |
|---|---|---|
| Order value placed | 4.99 bn | 100% |
| Truly lost to cancellation | 2.47 bn | 49% |
| Lost to refunds | 0.44 bn | 9% |
| **Real leak** | **2.91 bn** | **~58%** |

The double counting was real but small. **About PKR 0.45 bn (15%) of "cancelled" value was customers getting through on a later try.** The other **PKR 2.47 bn never came back.** Even on the strictest definition, **more than half of everything customers ordered never became revenue.**

This is a conservative estimate: it only counts a retry if it's the exact same product, by the same customer, within 2 days. A customer who switched to a different model or came back a week later counts as "lost".

### Chapter 1 in one paragraph

> Customers ordered PKR 4.99 bn, and about PKR 2.91 bn of it (58%) was truly lost. The leak isn't spread evenly. It sits in **expensive electronics paid for digitally**. Card, bank and wallet orders leak 75–87%, and more than half of their cancellations are followed by the same customer trying again. Cash on delivery, usually blamed, leaks the least. **The biggest problem is a checkout that fails on high-value orders, not customers who don't want to pay.**

### The dashboard (Power BI)

The dashboard has three pages (The Leak, Customers, Campaigns & risk). It connects directly to the cleaned BigQuery view (`orders_clean`) and is built on four DAX measures:

```
Total Order Value = SUM(orders_clean[grand_total])
Leaked Value      = CALCULATE([Total Order Value], orders_clean[order_outcome] <> "Kept sale")
Leak %            = DIVIDE([Leaked Value], [Total Order Value])
Orders            = DISTINCTCOUNT(orders_clean[increment_id])
```

Each chart title states the finding rather than describing the chart, and COD is highlighted in green on the payment chart so the main result is the first thing you see. The headline cards (PKR 4.99 bn, 3.35 bn, 67.3%, 409K orders) match the SQL results exactly.

### Chapter 2: Who's worth keeping

#### 2.1 Customer segments built on kept sales only (`10_create_customer_rfm`, `11_segment_summary`)

I scored every customer on **Recency, Frequency and Monetary value (RFM)**, but counted **only kept sales**. A cancelled order isn't a purchase, so a textbook RFM built on all orders would overstate how valuable many customers are. Recency is measured against the last date in the data (28 Aug 2018).

| Segment | Rule | Customers | % of customers | Kept (PKR) | % of kept revenue | Leaked (PKR) |
|---|---|---|---|---|---|---|
| **Never converted** | No order ever kept | **35,205** | **30.5%** | 0 | 0% | **1.11 bn** |
| One-time, lapsed | 1 kept order, 6+ months ago | 41,302 | 35.8% | 0.28 bn | 17.0% | 0.26 bn |
| **At risk** | 2+ kept orders, none in 6+ months | 19,712 | 17.1% | **0.62 bn** | **37.9%** | 0.84 bn |
| Needs attention | Everyone else | 10,704 | 9.3% | 0.13 bn | 7.7% | 0.24 bn |
| Loyal | 3+ kept orders, last within 6 months | 4,291 | 3.7% | 0.34 bn | 21.0% | 0.41 bn |
| New | 1 kept order, within 3 months | 2,830 | 2.5% | 0.03 bn | 1.8% | 0.11 bn |
| **Champions** | 5+ kept orders, last within 3 months | 1,281 | 1.1% | 0.24 bn | 14.6% | **0.38 bn** |

*Checks: customers add up to 115,325; kept value to PKR 1.63 bn and leaked value to PKR 3.35 bn, both matching Chapter 1.*

**What it shows:**

1. **1 in 3 customers never got a single order through.** These 35,205 people tried to spend **PKR 1.11 bn** (about PKR 31,700 each), **a third of the entire leak**. The company paid to bring them in and earned nothing.
2. **Fewer than 5% of customers bring in over a third of kept revenue.** Champions and Loyal customers (5,572 people) produce 35.6% of it.
3. **The biggest pot of revenue is slipping away.** "At risk" customers, good buyers who haven't ordered in 6+ months, hold 37.9% of kept revenue. Winning them back is likely the cheapest revenue available.
4. **Even the best customers lose more than they keep.** Champions average 21 successful orders, yet leaked PKR 0.38 bn against PKR 0.24 bn kept. They keep retrying, which fits the checkout story from Chapter 1.
5. **Two-thirds of customers (66%) either never converted or bought once and never returned.**

#### 2.2 Fewer customers come back over time (`12_cohort_repeat_rate`)

For each month, I took the customers whose **first kept order** was in that month and checked whether they had **another kept order within 90 days**. Cohorts after April 2018 are excluded because they haven't had 90 days to return.

| Cohort | New customers | Bought again within 90 days |
|---|---|---|
| Jul–Oct 2016 | 1,621–3,227 a month | **23–35%** |
| Nov 2016 (Blessed Friday) | 11,020 | 24.8% |
| Jan–Aug 2017 | 1,892–3,825 a month | 17–22% |
| Nov 2017 (Blessed Friday) | 12,082 | 20.6% |
| Feb 2018 | 4,129 | 23.2% |
| **Mar 2018** | 6,644 | **13.6%** (lowest) |

- **The repeat rate roughly halved in under two years.** Fewer new customers turned into regulars as the leak grew.
- **Blessed Friday customers are not one-time bargain hunters.** Both Blessed Friday cohorts were 4–6× larger than a normal month and came back at about the same rate as everyone else.
- **The March 2018 spike was different:** a big wave of new customers with the lowest return rate in the data.

![Dashboard page 2: Customers](page2_customers.png)
*Dashboard page 2: customer segments and cohort retention*

**Chapter 2 in one line:** *the checkout leak doesn't just lose orders, it loses customers, and the ones it keeps are coming back less often.*

### Chapter 3: Do campaigns work?

#### 3.1 Sale periods compared with normal days (`13_campaign_comparison`)

I labelled every order by period: **Blessed Friday** (November 2016 and 2017), **Ramadan** (27 May – 25 Jun 2017 and 17 May – 15 Jun 2018, approximate dates for Pakistan), the **Feb–Mar 2018 spike** found in Chapter 1, and **normal days**. Orders per day makes periods of different length comparable.

| Period | Days | Orders/day | Avg order (PKR) | Leak % | COD share | Phones share of value | Discount |
|---|---|---|---|---|---|---|---|
| **Blessed Friday** | 60 | **1,878** (5.3× normal) | **9,476** | **57.0%** (lowest) | 35.7% | 45.0% | **10.5%** (deepest) |
| Feb–Mar 2018 spike | 59 | 923 | 13,573 | 59.3% | 19.9% | 35.4% | 9.8% |
| Normal days | 610 | 357 | 12,164 | 72.0% | 55.9% | 50.7% | 3.6% |
| **Ramadan** | 60 | 394 | **22,314** | **75.6%** (highest) | 40.0% | **67.0%** | **2.5%** (lowest) |

- **Blessed Friday is the company's best event.** It sells 5× more per day than normal, with smaller baskets and the lowest leak of any period. Chapter 2 showed its new customers return at a normal rate, so it's not just attracting one-time bargain hunters.
- **Ramadan is phone-buying season, not a sale.** Orders per day barely rise (+10%), but the average order is almost twice as big, two-thirds of the value is phones, discounts are the smallest, and the leak is the highest. This is when the failing checkout costs the most.
- **Across periods, cheaper baskets leak less**, the same thread as Chapters 1 and 2.

#### 3.2 Why sale periods leak less (`14_payment_by_period`)

Sale periods use *less* cash on delivery, yet leak *less*. That looked like it contradicted Chapter 1, so I compared each payment method's share and leak rate across periods.

| Payment method | Share: Blessed Friday | Share: Feb–Mar 2018 | Share: Normal | Leak: Blessed Friday | Leak: Feb–Mar 2018 | Leak: Normal |
|---|---|---|---|---|---|---|
| COD | 35.7% | 19.9% | 55.9% | 47.9% | 54.6% | 46.3% |
| Payaxis (card) | 10.4% | 21.9% | 18.6% | 84.0% | **60.6%** | 81.7% |
| Easypay | 16.8% | 29.2% | 9.7% | 70.8% | **61.0%** | 84.4% |
| Bank Alfalah | n/a | 4.9% | 5.1% | n/a | 71.7% | 88.0% |
| JazzCash wallet | 11.5% | 4.9% | 2.3% | 66.8% | 82.6% | 66.7% |
| Jazz voucher | 6.0% | 1.7% | 2.1% | 64.3% | 47.7% | 61.2% |
| **Easypay voucher** | **15.9%** | 9.4% | 1.8% | **38.8%** | 47.6% | 51.8% |

*n/a: Bank Alfalah had no orders in either November.*

Two different reasons:

1. **Blessed Friday shifted customers to vouchers.** Vouchers (paid in cash at a shop, outside the website's payment page) were **22% of Blessed Friday orders**, against **4% on normal days**, and Easypay voucher orders leaked only **38.8%**, the lowest rate anywhere in the data.
2. **In Feb–Mar 2018, the online methods themselves worked much better.** Card (Payaxis) and Easypay orders leaked about **61%**, against **82–84% on normal days**, at a similar average order size. Something about the payment flow was different in those two months. The data can't say what (a payment partner promotion, a technical fix, or different customers), but it shows **the digital leak isn't fixed: it can drop by 20+ points.**

Meanwhile **COD stays at 46–55% in every period.** It's steady. The **digital methods are what swing**, between 60% and 88%. That's the strongest evidence so far that **the checkout, not the customer, is the problem.**

![Dashboard page 3: Campaigns and risk](page3_campaigns_risk.png)
*Dashboard page 3: sale periods compared, plus the prediction model result*

**Chapter 3 in one line:** *the events that work move customers to payment routes that don't fail; the season that fails is the one where people buy expensive phones through the payment page.*

### Chapter 4: Predicting lost orders

**Question:** can the company tell, at the moment an order is placed, whether it's likely to be lost, and how much money would that put within reach?

#### 4.1 One row per order, using only what's known at checkout (`15_create_order_features`)

I built a table with one row per order (408,781 orders, 49.4% lost) containing only information available **when the order is placed**: payment method, main product category, order value, number of items, discount, sale period, day of week, and the customer's **previous** orders and how many of them were kept.

The customer-history columns count **only earlier orders**. Using anything from after the order (such as later cancellations) would be **data leakage**: the model would look accurate in testing but fail in real use.

#### 4.2 The model (`02_cancellation_model.ipynb`)

- **Model:** gradient boosting (scikit-learn `HistGradientBoostingClassifier`), a standard, strong choice for table data
- **Honest test:** trained on orders **before March 2018** (~320K) and tested on the **next 6 months** (Mar–Aug 2018, 87,733 orders) that it had never seen, which is how it would be used in real life
- **Result: AUC 0.785** on the unseen months (0.5 = guessing, 1.0 = perfect)

#### 4.3 What it means in money

| | Top 10% riskiest orders | Top 20% riskiest orders |
|---|---|---|
| Orders flagged | 8,773 | 17,547 |
| Share that were really lost | **94.9%** | **90.5%** |
| Lost value inside them | **PKR 575 m** | **PKR 802 m** |
| Share of all lost value (test months) | **46.5%** | **64.8%** |

*Total lost value in the 6 test months: PKR 1,238 m.*

**Flagging just 1 in 10 orders captures almost half of the money at risk**, and because 95% of flagged orders really were lost, very few good customers would be disturbed.

The model **finds** the money; it doesn't save it by itself. What it's worth depends on what the company does with a flagged order: offering a voucher or cash on delivery instead of the card page, retrying the payment, or a confirmation call. As a scenario: **if an intervention saved 1 in 4 of the top-10% orders, that's about PKR 144 million over 6 months.** That's an assumption to test (for example with an A/B test), not a result.

#### 4.4 What drives the risk

I measured how much the model's accuracy (AUC) drops when each factor is scrambled (permutation importance, on 8,000 test orders):

| Factor | AUC drop when scrambled |
|---|---|
| **Payment method** | **0.105** |
| **Customer's past kept rate** | **0.081** |
| **Discount %** | **0.065** |
| Order value | 0.031 |
| Number of previous orders | 0.029 |
| Main category | 0.014 |
| Number of items | 0.013 |
| Previous kept orders, sale period, first order, day of week | ≈ 0 |

- **How the customer pays is the single strongest signal**, even with order value and category in the model. That's the checkout story from Chapters 1 and 3, confirmed a third way.
- **A customer's history predicts their next order.** If their past orders failed, the next one probably will too. That matches the 35,205 "never converted" customers in Chapter 2.
- **Discount matters,** in line with Chapter 3, where deep-discount events leaked less.
- Factors that overlap (order value and category, for example) share their importance, so the exact ranking of the smaller ones shouldn't be over-read.

**Chapter 4 in one line:** *the orders that will be lost are predictable at checkout, mainly from how the customer pays and whether their past orders went through, and the riskiest 10% hold almost half the lost money.*

---

## 6. Recommendations

The full reasoning is in the **[CEO memo](CEO_memo.md)**. In short:

| # | Recommendation | Based on | How to measure |
|---|---|---|---|
| 1 | **Fix the digital payment step for high-value orders first.** Pull gateway failure logs, find what changed in Feb–Mar 2018, and offer "try another way" (COD or voucher) when a payment fails, starting with phones. | Payment method is the strongest predictor (Ch. 4); digital leak swings 60–88% while COD stays 46–55% (Ch. 3) | Weekly digital leak rate on orders over PKR 15,000; first target ~61% (the Feb–Mar 2018 level) |
| 2 | **Score orders at checkout and protect the riskiest 10%** with voucher/COD options or a confirmation call. | Top 10% holds PKR 575 m of lost value, 95% precision (Ch. 4) | A/B test; scenario: saving 1 in 4 ≈ **PKR 144 m per 6 months** |
| 3 | **Bring the Blessed Friday playbook to Ramadan and to lapsed customers**: voucher/COD push for phones in Ramadan, win-back for 19,712 at-risk and 35,205 never-converted customers. | Blessed Friday: 5× orders/day, lowest leak, normal return rate (Ch. 1–3); Ramadan: highest leak (Ch. 3); at-risk = 37.9% of kept revenue (Ch. 2) | Ramadan leak vs prior year; 90-day win-back rate |

---

## 7. Limitations

- The data ends in **August 2018**. Pakistan's digital payments have changed a lot since then, so today's leak rates may differ. The method still applies.
- `grand_total` is recorded per order line. Order-level values are sums of their lines.
- There's no payment-gateway or courier log, so a **failed payment**, a **customer cancelling** and a **refusal at the door** can't be told apart directly. The retry analysis (query 08) is an indirect test.
- Status meanings are inferred from the company's own `bi_status` mapping, not confirmed with the company.

---

## 8. Repository

```
├── README.md
├── 01_load_data_to_bigquery.ipynb   # Colab: Kaggle → clean → BigQuery
├── 00_baseline_numbers.sql          # SQL queries, numbered in the order written
├── 01_value_by_status.sql
├── 02_status_vs_bi_status.sql
├── 02b_status_compact.sql
├── 03_create_orders_clean.sql
├── 04_leak_overall.sql
├── 05_leak_by_payment_method.sql
├── 06_leak_by_category.sql
├── 07_leak_by_month.sql
├── 08_cancel_then_reorder.sql
├── 09_true_leak.sql
├── 10_create_customer_rfm.sql
├── 11_segment_summary.sql
├── 12_cohort_repeat_rate.sql
├── 13_campaign_comparison.sql
├── 14_payment_by_period.sql
├── 15_create_order_features.sql
├── 15b_check_order_features.sql
├── 16_create_dashboard_views.sql    # views for dashboard pages 2–3
├── 02_cancellation_model.ipynb      # Colab: prediction model
├── CEO_memo.md                      # 2-page memo with 3 recommendations
├── the-checkout-leak.pbix           # Power BI dashboard
├── page1_the_leak.png               # Dashboard page 1: The Leak
├── page2_customers.png              # Dashboard page 2: Customers
└── page3_campaigns_risk.png         # Dashboard page 3: Campaigns & risk
```

---

## 9. What's next: Part 2, "Ask the Data"

Once the analysis is done, I'll build an **AI analyst** that answers business questions from this same database with read-only access. I'll test it on 30 questions whose correct answers come from the SQL above, and document where it gets things wrong.

---

*Built by Ayesha Khalid · [GitHub](https://github.com/Ayeshakhalid321) · ayesh.khalid@yahoo.com*
