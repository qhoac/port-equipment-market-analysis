select count(*) as total_lots,
 count(distinct tender_id)  as tender_count,
 count(nmck) as price,
 sum(nmck) as sum_nmck,
 AVG(nmck) as mean_nmck
from staging_procurement

select 
count(distinct work_type) as count_work,
count(distinct tender_id)  as tender_count,
count(nmck) as count_nmck,
sum(nmck) as sum_nmck
from staging_procurement

M2  Структура спроса по видам работ
Ремонт и поставка запчастей формируют около 79% закупочных лотов, тогда как поставка
кранов формирует около 77% наблюдаемого денежного объема рынка. Это свидетельствует о
высокой концентрации денежных средств в сегменте дорогостоящего оборудования. Ремонт и
поставка запчастей характеризуются более высокой частотой возникновения спроса.
select 
work_type, 
count(lot) as count_lot,
round(count(lot)*100.0/( select count(*) from staging_procurement),2) as dol_lot,
round(sum(nmck)*100.0/(select sum(nmck) from staging_procurement),2) as dol_nmck
from staging_procurement
group by work_type
order by dol_nmck  desc;

M3  Ценовые сегменты
Высокая вариативность НМЦК внутри категорий свидетельствует о неоднородности закупочных
лотов. Для характеристики типичного бюджета целесообразно использовать медиану и
межквартильный размах, а для более точного сравнения — дополнительно сегментировать
данные по ОКПД2.
select work_type, 
round(AVG(nmck),2) as mean_nmck,
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY nmck) as median_nmck,
round(stddev_samp(nmck),2) as std_nmck,
PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY nmck) as q1_nmck,
PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY nmck) as q3_nmck,
round(stddev_samp(nmck)*100.0/AVG(nmck),2) as CV,
PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY nmck)-PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY nmck) as IQR
from staging_procurement
group by work_type
HAVING COUNT(nmck) >= 5
order by mean_nmck desc

M4  География спроса
география спроса по зонам демонстриурет очень сильные выбросы.
Основная доля прибыли( с учетом выбросов) приходится на европейскую часть.
Это связано с тем, что европейские порты покупали дорогостоящие краны.
Больше всего покупателей тоже в европейской зоне.
Урал и Сибирь уступает по количеству портом и покупателей, но медианное значение у него самое большое,
в данном случае это важный значок.
select
zone,
count(distinct subject) as count_zone,
count(distinct customer) as count_customer,
sum(nmck) as sum_nmck,
PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY nmck) as median_nmck,
round(sum(nmck)*100.0/
(select sum(nmck) from staging_procurement),2) as dol_nmck
from staging_procurement
GROUP BY zone
order by count_zone desc

M5  Денежная концентрация по видам работ
крупнейший рынок в целом не обязательно является крупнейшим рынком для конкретной услуги.
Денежные показатели отражают сумму известных НМЦК, а не прибыль.
WITH market_zone AS (
SELECT
zone,
work_type,
COUNT(*) AS total_lots,
SUM(nmck) AS total_nmck
FROM staging_procurement
GROUP BY zone, work_type),
ranked AS (
SELECT
zone,
work_type,
total_lots,
total_nmck,
SUM(total_nmck) OVER (PARTITION BY zone) AS zone_total,
DENSE_RANK() OVER (PARTITION BY zone
ORDER BY total_nmck DESC NULLS LAST) AS ranking
FROM market_zone
WHERE total_nmck IS NOT NULL)
SELECT
zone,
work_type,
total_lots,
total_nmck,
zone_total,
ROUND(total_nmck * 100.0 /NULLIF(zone_total, 0), 2
) AS share_pct,
ranking
FROM ranked
WHERE ranking <= 3
ORDER BY zone, ranking;

M6  Годовая динамика
c 2020 fyчался спад динамики лотов, в 2022 тоже. НМЦК сохраняет почти стабильный рост.
SELECT
year,
COUNT(*) AS total_lots,
COUNT(DISTINCT tender_id) AS tender_count,
COUNT(nmck) AS priced_lots,
SUM(nmck) AS total_nmck
FROM staging_procurement
WHERE year BETWEEN 2018 AND 2025
GROUP BY year
ORDER BY year;
WITH yearly AS (
SELECT
year,
COUNT(*) AS total_lots,
COUNT(DISTINCT tender_id) AS tender_count,
 COUNT(nmck) AS priced_lots,
SUM(nmck) AS total_nmck
FROM staging_procurement
WHERE year BETWEEN 2018 AND 2025
GROUP BY year),
previous AS (
SELECT *,
LAG(year) OVER (
ORDER BY year
) AS prev_year,
LAG(total_lots) OVER (
ORDER BY year
) AS prev_lots,
LAG(total_nmck) OVER (
ORDER BY year
) AS prev_nmck
FROM yearly)
SELECT *,
CASE WHEN year = prev_year + 1 THEN
ROUND(
(total_lots - prev_lots) * 100.0
/ NULLIF(prev_lots, 0), 2)
END AS yoy_lots,
CASE WHEN year = prev_year + 1 THEN
ROUND(
(total_nmck - prev_nmck) * 100.0
/ NULLIF(prev_nmck, 0), 2 )
END AS yoy_nmck
FROM previous
ORDER BY year;

M7  Сезонный профиль спроса
Спрос растет к концу года.
WITH calendar AS (
    SELECT
        GENERATE_SERIES(
            DATE '2018-01-01',
            DATE '2025-12-01',
            INTERVAL '1 month'
        )::date AS period
),
monthly AS (
    SELECT
        DATE_TRUNC('month', date)::date AS period,
        work_type,
        COUNT(*) AS total_lots
    FROM staging_procurement
    GROUP BY 1, 2
),
full_grid AS (
    SELECT
        c.period,
        w.work_type,
        COALESCE(m.total_lots, 0) AS total_lots
    FROM calendar AS c
    CROSS JOIN work_types AS w
    LEFT JOIN monthly AS m
        ON c.period = m.period
        AND w.work_type = m.work_type
)
SELECT
    work_type,
    EXTRACT(MONTH FROM period)::int AS month,
    ROUND(AVG(total_lots), 2) AS avg_lots
FROM full_grid
GROUP BY work_type, month
ORDER BY work_type, month;
