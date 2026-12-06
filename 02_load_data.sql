CREATE TABLE staging_procurement (
    tender_id TEXT,
    lot INTEGER,
    title TEXT,
    nmck NUMERIC(18, 2),
    okpd2 TEXT,
    okpd2_name TEXT,
    customer TEXT,
    placer TEXT,
    date DATE,
    crane_model TEXT,
    work_type TEXT,
    place TEXT,
    crane_class TEXT,
    is_crane_purchase BOOLEAN,
    subject TEXT,
    zone TEXT,
    year INTEGER,
    month INTEGER
   
);

SELECT DISTINCT work_type
FROM staging_procurement;
INSERT INTO work_types (work_type)
SELECT DISTINCT work_type
FROM staging_procurement;
SELECT *
FROM work_types;

select distinct crane_class
from staging_procurement;
insert into crane_classes (crane_class)
select distinct crane_class
from staging_procurement;
select *
from crane_classes

INSERT INTO organizations (organization_name)
select customer
from staging_procurement
union 
select placer
from staging_procurement
ON CONFLICT (organization_name) DO NOTHING;

select *
from organizations

INSERT INTO product_codes (okpd2)
SELECT DISTINCT okpd2
FROM staging_procurement
ON CONFLICT (okpd2) DO NOTHING;
select *
FROM product_codes;

INSERT INTO regions (subject, zone)
SELECT DISTINCT subject, zone
FROM staging_procurement
ON CONFLICT (subject, zone) DO NOTHING;
select *
from regions

SELECT tender_id
FROM staging_procurement
GROUP BY tender_id
HAVING COUNT(DISTINCT (customer, placer, date)) > 1;

INSERT INTO tenders (tender_id, customer_id, placer_id, date)
SELECT DISTINCT
    s.tender_id,
    c.organization_id AS customer_id,
    p.organization_id AS placer_id,
    s.date
FROM staging_procurement AS s

JOIN organizations AS c
    ON s.customer = c.organization_name

JOIN organizations AS p
    ON s.placer = p.organization_name

select *
from tenders

insert into  lots (
    tender_id,
    lot,
    title,
    nmck,
    okpd2,
    crane_model,
    work_type_id,
    crane_class_id,
    region_id,
    place,
    is_crane_purchase
 )
select
    s.tender_id,
    s.lot,
    s.title,
    s.nmck,
    s.okpd2,
    s.crane_model,
    w.work_type_id,
    c.crane_class_id,
    r.region_id,
    s.place,
    s.is_crane_purchase
FROM staging_procurement AS s
JOIN work_types AS w
    ON s.work_type = w.work_type
JOIN crane_classes AS c
    ON  s.crane_class = c.crane_class
JOIN regions AS r
    ON s.subject = r.subject
    AND s.zone = r.zone
select*
from lots

