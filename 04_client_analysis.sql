C1  Профиль заказчиков
очень интересная таблица.  В будущем стоит удалить порты , которые опубликованы последний раз 
хотя бы с 2024 года. Некотрые публикации последние 2019 года.
Самый дорогие медианые значения, это когда единственный слот на покупку крана.
select 
customer,
count(tender_id) as count_tender,
count(lot) as count_lots,
count(nmck) as count_nmck,
sum(nmck) as sum_nmck,
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY nmck) as median_nmck,
count(distinct work_type) as count_work_type,
MIN(date) as first_date,
Max(date) as last_date
from staging_procurement
group by customer

C2  Топ-10% заказчиков
WITH customer_metrics AS (
    SELECT
        t.customer_id,
        o.organization_name AS customer,
        COUNT(DISTINCT t.tender_id) AS tender_count,
        SUM(l.nmck) AS total_nmck
    FROM tenders AS t
    JOIN organizations AS o
        ON t.customer_id = o.organization_id
    JOIN lots AS l
        ON t.tender_id = l.tender_id
    GROUP BY
        t.customer_id,
        o.organization_name
),
ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (
            ORDER BY total_nmck DESC NULLS LAST,
                     customer_id
        ) AS rank_nmck,
        ROW_NUMBER() OVER (
            ORDER BY tender_count DESC,
                     customer_id
        ) AS rank_tenders,
        CEIL(COUNT(*) OVER () * 0.1) AS top_n
    FROM customer_metrics
)
SELECT
    customer_id,
    customer,
    tender_count,
    total_nmck,
    rank_nmck,
    rank_tenders,
    CASE
        WHEN rank_nmck <= top_n
         AND rank_tenders <= top_n
            THEN 'Лидер по обоим показателям'
        WHEN rank_nmck <= top_n
            THEN 'Лидер по НМЦК'
        WHEN rank_tenders <= top_n
            THEN 'Лидер по активности'
    END AS customer_segment
FROM ranked
WHERE rank_nmck <= top_n
   OR rank_tenders <= top_n
ORDER BY rank_nmck;

C3  CR5 и HHI
по сумме НМЦК: высокую концетрацию продемонстрировали дефектовка, монтаж и поставка кранов.
WITH company_shares AS (
SELECT 
work_type,
customer,
SUM(nmck) AS company_revenue,
SUM(nmck) * 1.0 / SUM(SUM(nmck)) OVER (PARTITION BY work_type) AS share,
ROW_NUMBER() OVER (PARTITION BY work_type ORDER BY SUM(nmck) DESC) AS rn
FROM staging_procurement
GROUP BY work_type, customer
)
SELECT 
work_type,
ROUND(SUM(CASE WHEN rn <= 5 THEN share ELSE 0 END) * 100, 2) AS cr5_pct,
ROUND(SUM(POWER(share * 100, 2)), 2) AS hhi_index
FROM company_shares
GROUP BY work_type
ORDER BY work_type;
по количеству тендеров высокую концетрацию демонстрируют монтаж и сервис/ТО
WITH tenders_shares AS (
SELECT 
work_type,
tender_id ,
COUNT(distinct tender_id ) AS count_tender,
COUNT(distinct tender_id ) * 1.0 / COUNT(COUNT(distinct tender_id )) OVER (PARTITION BY work_type) AS share,
ROW_NUMBER() OVER (PARTITION BY work_type ORDER BY COUNT(distinct tender_id ) DESC) AS rn
FROM staging_procurement
GROUP BY work_type, tender_id
)
SELECT 
work_type,
ROUND(SUM(CASE WHEN rn <= 5 THEN share ELSE 0 END) * 100, 2) AS cr5_pct,
ROUND(SUM(POWER(share * 100, 2)), 2) AS hhi_index
FROM tenders_shares
GROUP BY work_type
ORDER BY work_type;

C4  ABC-сегментация
ключевые заказчики: Мурманский порт, Туапсинский порт, Находкинский порт
WITH customers AS (
    SELECT customer,
           SUM(nmck) AS total_nmck
    FROM staging_procurement
    GROUP BY customer
    HAVING COUNT(nmck) > 0
),
abc AS (
    SELECT *,
        total_nmck * 100.0 / SUM(total_nmck) OVER ()
            AS share_pct,

        SUM(total_nmck) OVER (ORDER BY total_nmck DESC, customer)
        * 100.0 / SUM(total_nmck) OVER ()
            AS cumulative_pct
    FROM customers
)
SELECT *,
    CASE
        WHEN cumulative_pct <= 80 THEN 'A'
        WHEN cumulative_pct <= 95 THEN 'B'
        ELSE 'C'
    END AS abc_class
FROM abc
ORDER BY total_nmck DESC, customer;

