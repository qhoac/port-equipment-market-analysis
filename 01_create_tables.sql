-- 1. Organizations
CREATE TABLE IF NOT EXISTS organizations (
    organization_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_name TEXT NOT NULL UNIQUE
);

-- 2. Work types
CREATE TABLE IF NOT EXISTS work_types (
    work_type_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    work_type TEXT NOT NULL UNIQUE
);

-- 3. Crane classes
CREATE TABLE IF NOT EXISTS crane_classes (
    crane_class_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    crane_class TEXT NOT NULL UNIQUE
);

-- 4. Product codes
CREATE TABLE IF NOT EXISTS product_codes (
    okpd2 TEXT PRIMARY KEY
);

-- 5. Regions
CREATE TABLE IF NOT EXISTS regions (
    region_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    subject TEXT NOT NULL,
    zone TEXT NOT NULL,
    UNIQUE (subject, zone)
);

-- 6. Tenders
CREATE TABLE IF NOT EXISTS tenders (
    tender_id TEXT PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES organizations(organization_id),
    placer_id INTEGER NOT NULL REFERENCES organizations(organization_id),
    date DATE NOT NULL
);

-- 7. Lots
CREATE TABLE IF NOT EXISTS lots (
    tender_id TEXT NOT NULL REFERENCES tenders(tender_id),
    lot INTEGER NOT NULL,
    title TEXT NOT NULL,
    nmck NUMERIC(18, 2) CHECK (nmck > 0),
    okpd2 TEXT NOT NULL REFERENCES product_codes(okpd2),
    crane_model TEXT,
    work_type_id INTEGER NOT NULL REFERENCES work_types(work_type_id),
    crane_class_id INTEGER NOT NULL REFERENCES crane_classes(crane_class_id),
    region_id INTEGER NOT NULL REFERENCES regions(region_id),
    place TEXT,
    is_crane_purchase BOOLEAN NOT NULL,

    PRIMARY KEY (tender_id, lot)
);