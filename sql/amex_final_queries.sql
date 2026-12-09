-- Amex India card analysis (RBI data, Apr 2023 to Mar 2026)
-- Note: column names were shortened by the import tool (credit_cards_out = credit_cards_outstanding,
-- online_value_rs0 = online_value_rs000, other_value_rs00 = other_value_rs000). Values are in Rs '000.

DROP VIEW IF EXISTS bm_fy;
DROP VIEW IF EXISTS bank_month;

-- View 1: bank-month data with spend in rupees and the main metrics
CREATE VIEW bank_month AS
SELECT month, bank, section, credit_cards_out,
       (pos_value_rs000 + online_value_rs0 + other_value_rs00) * 1000.0 AS total_spend_rs,
       (pos_value_rs000 + online_value_rs0 + other_value_rs00) * 1000.0
           / NULLIF(credit_cards_out, 0) AS spend_per_card,
       (pos_value_rs000 + online_value_rs0 + other_value_rs00) * 1000.0
           / NULLIF(pos_volume + online_volume + other_volume, 0) AS avg_ticket,
       online_value_rs0 * 1.0
           / NULLIF(pos_value_rs000 + online_value_rs0 + other_value_rs00, 0) AS online_share
FROM cards
WHERE bank <> 'TOTAL';


-- View 2: adds the financial year (Apr to Mar)
CREATE VIEW bm_fy AS
SELECT *,
       CASE WHEN month BETWEEN '2023-04' AND '2024-03' THEN 'FY24'
            WHEN month BETWEEN '2024-04' AND '2025-03' THEN 'FY25'
            WHEN month BETWEEN '2025-04' AND '2026-03' THEN 'FY26'
            END AS fy
FROM bank_month;

-- Q1: Amex monthly trend vs the same month last year
WITH a AS (
    SELECT month, credit_cards_out, total_spend_rs, spend_per_card,
           LAG(credit_cards_out, 12) OVER w AS cards_ly,
           LAG(total_spend_rs, 12) OVER w AS total_spend_rs_ly,
           LAG(spend_per_card, 12) OVER w AS spend_per_card_ly
    FROM bank_month
    WHERE bank LIKE 'AMERICAN EXPRESS%'
    WINDOW w AS (ORDER BY month)
)
SELECT month, credit_cards_out, total_spend_rs, spend_per_card,
       ROUND(100.0 * ((credit_cards_out * 1.0 / cards_ly) - 1), 1) AS cards_yoy_pct,
       ROUND(100.0 * ((total_spend_rs * 1.0 / total_spend_rs_ly) - 1), 1) AS spend_yoy_pct,
       ROUND(100.0 * ((spend_per_card * 1.0 / spend_per_card_ly) - 1), 1) AS spend_per_card_yoy_pct
FROM a
ORDER BY month;

-- Q2: Amex by financial year (average cards, total spend, monthly spend per card)
SELECT fy,
       ROUND(AVG(credit_cards_out), 0) AS avg_cards,
       ROUND(SUM(total_spend_rs) / 1000000000.0, 1) AS total_spend_bn_rs,
       ROUND(AVG(total_spend_rs) / AVG(credit_cards_out), 0) AS monthly_spend_per_card
FROM bm_fy
WHERE bank LIKE 'AMERICAN EXPRESS%'
GROUP BY fy
ORDER BY fy;

-- Q3: Year-on-year growth in spend, cards and spend per card 
WITH f AS (
    SELECT fy,
           AVG(credit_cards_out) AS avg_cards,
           SUM(total_spend_rs) / 1000000000.0 AS total_spend_bn_rs,
           AVG(total_spend_rs) / AVG(credit_cards_out) AS monthly_spend_per_card
    FROM bm_fy
    WHERE bank LIKE 'AMERICAN EXPRESS%'
    GROUP BY fy
)
SELECT fy,
       ROUND(100.0 * (total_spend_bn_rs / LAG(total_spend_bn_rs) OVER w - 1), 1) AS spend_growth_pct,
       ROUND(100.0 * (avg_cards / LAG(avg_cards) OVER w - 1), 1) AS cards_growth_pct,
       ROUND(100.0 * (monthly_spend_per_card / LAG(monthly_spend_per_card) OVER w - 1), 1) AS spend_per_card_growth_pct
FROM f
WINDOW w AS (ORDER BY fy)
ORDER BY fy;

-- Q4: FY26 spend per card, Amex vs peers
WITH f AS (
    SELECT bank, AVG(total_spend_rs) / AVG(credit_cards_out) AS spend_per_card
    FROM bm_fy
    WHERE fy = 'FY26'
      AND bank IN ('AMERICAN EXPRESS BANKING CORPORATION', 'HDFC BANK LTD', 'ICICI BANK LTD',
                   'STATE BANK OF INDIA', 'AXIS BANK LTD', 'CITI BANK', 'HSBC LTD',
                   'STANDARD CHARTERED BANK LTD')
    GROUP BY bank
)
SELECT bank,
       ROUND(spend_per_card, 0) AS spend_per_card,
       ROUND((SELECT spend_per_card
              FROM f
              WHERE bank LIKE 'AMERICAN EXPRESS%') / spend_per_card, 2) AS amex_multiple
FROM f
ORDER BY spend_per_card DESC;
