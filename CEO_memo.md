# Memo: Where our order value is leaking, and the three fixes to start with

**To:** Chief Executive Officer
**From:** Ayesha Khalid, Data / BI Analyst
**Date:** December 2026
**Data:** 584,524 order lines (408,781 orders, 115,325 customers), 1 Jul 2016 – 28 Aug 2018

*Portfolio exercise based on Pakistan's Largest E-Commerce Dataset (public, Kaggle). Full analysis, SQL and dashboard: [github.com/Ayeshakhalid321/the-checkout-leak](https://github.com/Ayeshakhalid321/the-checkout-leak)*

---

## The bottom line

Customers placed orders worth **PKR 4.99 billion**. About **PKR 2.91 billion (58%) never became revenue**, even after removing customers who failed and then succeeded on a later try.

The usual explanation, that cash on delivery is the problem, doesn't hold up. **The leak is at our digital checkout, on high-value orders, mostly phones.** It is also costing us customers, not just orders. And it is predictable at the moment an order is placed.

## What the data shows

1. **Cash on delivery is the steadiest payment method, not the worst.** COD loses 46–55% of order value in every period. Card, bank and wallet orders lose 75–87% on a normal day.
2. **The customers wanted the product.** More than half of cancelled card and wallet orders were followed by the same customer trying to buy the same item again within 2 days. Many of those retries failed too.
3. **Phones carry the problem.** Mobiles & Tablets is about half of all order value and over half of all leaked value. Ramadan, when two-thirds of order value is phones, has the highest leak of the year (75.6%).
4. **The leak costs us customers.** 35,205 customers (1 in 3) never had a single order go through, after trying to spend PKR 1.11 billion. The share of new customers who buy again within 90 days fell from 23–35% in 2016 to 13.6% by March 2018.
5. **It can be fixed, because it has been better.** In Feb–Mar 2018, card and Easypay orders leaked about 61% instead of 82–84%, at similar order sizes. On Blessed Friday, 22% of customers paid by voucher, and voucher orders leaked only 39%.
6. **Risky orders are predictable.** A model tested on six months it hadn't seen flags the riskiest 10% of orders; 95% of them were lost, and together they held **PKR 575 million**, almost half of all lost value in that period.

## Three recommendations

### 1. Fix the digital payment step for high-value orders first
- **Why:** payment method is the strongest single predictor of a lost order, and digital methods are where the leak swings between 60% and 88%.
- **What to do:** pull payment-gateway failure logs for card, Easypay, JazzCash and Bank Alfalah; find what changed in Feb–Mar 2018 when the leak dropped; add an instant "try another way" option (COD or voucher) when a payment fails, starting with Mobiles & Tablets.
- **How to measure:** digital-payment leak rate on orders over PKR 15,000, tracked weekly. The Feb–Mar 2018 level (~61%) is a realistic first target.

### 2. Use a risk score at checkout to protect the riskiest 10% of orders
- **Why:** 1 in 10 orders holds almost half of the money at risk, and the score is right 95% of the time, so few good customers are disturbed.
- **What to do:** for flagged orders, offer voucher or COD payment up front, and confirm high-value orders by phone before dispatch.
- **Expected impact:** PKR 575 million sat inside flagged orders over six months. **If the intervention saved 1 in 4 of them, that is about PKR 144 million in six months.** This is a planning assumption: test it with an A/B test (half of flagged orders get the intervention) before rolling out.

### 3. Bring the Blessed Friday playbook to Ramadan and to lapsed customers
- **Why:** Blessed Friday sells 5× more per day than normal with the lowest leak (57%), and its new customers return at a normal rate. Ramadan has the biggest baskets but few discounts and the highest leak.
- **What to do:** promote voucher and COD payment for phones during Ramadan; run a win-back campaign for the 19,712 "at risk" customers (good past buyers, no order in 6+ months, 37.9% of kept revenue); invite the 35,205 never-converted customers back with a voucher payment option.
- **How to measure:** Ramadan leak rate compared with the previous year; win-back rate of the at-risk segment within 90 days.

## Caveats

- The data ends in August 2018; payment habits have changed since, so today's rates will differ. The approach still applies.
- There are no payment-gateway or courier logs, so a failed payment, a customer cancelling and a refused delivery can't be told apart directly. Recommendation 1 starts by getting that data.
- The PKR 144 million figure is a scenario, not a forecast.

## Next steps (first 30 days)

1. Get payment-gateway failure data for Feb–Jul 2018 (Recommendation 1).
2. Agree the intervention for flagged orders and set up the A/B test (Recommendation 2).
3. Plan the voucher/COD push for the next Ramadan and the at-risk win-back campaign (Recommendation 3).
