PRAGMA foreign_keys = ON;

CREATE TABLE profiles (
  id TEXT PRIMARY KEY,
  email TEXT NOT NULL,
  display_name TEXT NOT NULL,
  phone TEXT,
  role TEXT NOT NULL DEFAULT 'member'
    CHECK (role IN ('member','venue_admin','platform_admin','super_admin')),
  preferences TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE service_categories (
  id TEXT PRIMARY KEY,
  slug TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL UNIQUE,
  created_at TEXT NOT NULL
);

CREATE TABLE venues (
  id TEXT PRIMARY KEY,
  owner_id TEXT REFERENCES profiles(id),
  category_id TEXT NOT NULL REFERENCES service_categories(id),
  slug TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  location_name TEXT NOT NULL,
  latitude REAL,
  longitude REAL,
  timezone TEXT NOT NULL DEFAULT 'Asia/Thimphu',
  currency TEXT NOT NULL DEFAULT 'BTN',
  rating REAL NOT NULL DEFAULT 0 CHECK (rating BETWEEN 0 AND 5),
  status TEXT NOT NULL DEFAULT 'draft'
    CHECK (status IN ('draft','active','maintenance','offline')),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE venue_staff (
  venue_id TEXT NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  user_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'manager',
  PRIMARY KEY (venue_id, user_id)
);

CREATE TABLE venue_resources (
  id TEXT PRIMARY KEY,
  venue_id TEXT NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  resource_type TEXT NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1)),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE services (
  id TEXT PRIMARY KEY,
  venue_id TEXT NOT NULL REFERENCES venues(id) ON DELETE CASCADE,
  category_id TEXT NOT NULL REFERENCES service_categories(id),
  name TEXT NOT NULL,
  duration_minutes INTEGER NOT NULL CHECK (duration_minutes > 0 AND duration_minutes % 30 = 0),
  price REAL NOT NULL CHECK (price >= 0),
  currency TEXT NOT NULL DEFAULT 'BTN',
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1)),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE service_resources (
  service_id TEXT NOT NULL REFERENCES services(id) ON DELETE CASCADE,
  resource_id TEXT NOT NULL REFERENCES venue_resources(id) ON DELETE CASCADE,
  PRIMARY KEY (service_id, resource_id)
);

CREATE TABLE availability_rules (
  id TEXT PRIMARY KEY,
  resource_id TEXT NOT NULL REFERENCES venue_resources(id) ON DELETE CASCADE,
  day_of_week INTEGER NOT NULL CHECK (day_of_week BETWEEN 0 AND 6),
  start_time TEXT NOT NULL,
  end_time TEXT NOT NULL,
  slot_interval_minutes INTEGER NOT NULL DEFAULT 30 CHECK (slot_interval_minutes > 0),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1)),
  UNIQUE(resource_id, day_of_week, start_time, end_time)
);

CREATE TABLE availability_exceptions (
  id TEXT PRIMARY KEY,
  resource_id TEXT NOT NULL REFERENCES venue_resources(id) ON DELETE CASCADE,
  starts_at TEXT NOT NULL,
  ends_at TEXT NOT NULL,
  is_available INTEGER NOT NULL DEFAULT 0 CHECK (is_available IN (0,1)),
  reason TEXT,
  CHECK (ends_at > starts_at)
);

CREATE TABLE bookings (
  id TEXT PRIMARY KEY,
  reference TEXT NOT NULL UNIQUE,
  customer_id TEXT NOT NULL REFERENCES profiles(id),
  venue_id TEXT NOT NULL REFERENCES venues(id),
  resource_id TEXT NOT NULL REFERENCES venue_resources(id),
  service_id TEXT NOT NULL REFERENCES services(id),
  starts_at TEXT NOT NULL,
  ends_at TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'confirmed'
    CHECK (status IN ('pending','confirmed','completed','cancelled','rejected','no_show')),
  customer_name TEXT NOT NULL,
  customer_email TEXT NOT NULL,
  customer_phone TEXT,
  notes TEXT,
  subtotal REAL NOT NULL,
  service_fee REAL NOT NULL DEFAULT 0,
  total_amount REAL NOT NULL,
  currency TEXT NOT NULL,
  payment_status TEXT NOT NULL DEFAULT 'pay_at_venue'
    CHECK (payment_status IN ('pay_at_venue','pending','paid','refunded','failed')),
  cancellation_reason TEXT,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  CHECK (ends_at > starts_at)
);

-- One row per reserved 30-minute unit. This unique key is the database-level
-- concurrency guard: D1 batch transactions roll back the entire booking if any
-- requested unit was claimed concurrently.
CREATE TABLE booking_slots (
  booking_id TEXT NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
  resource_id TEXT NOT NULL REFERENCES venue_resources(id),
  starts_at TEXT NOT NULL,
  PRIMARY KEY (resource_id, starts_at)
);

CREATE TABLE booking_status_history (
  id TEXT PRIMARY KEY,
  booking_id TEXT NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
  from_status TEXT,
  to_status TEXT NOT NULL,
  changed_by TEXT REFERENCES profiles(id),
  reason TEXT,
  created_at TEXT NOT NULL
);

CREATE TABLE notifications (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  booking_id TEXT REFERENCES bookings(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  read_at TEXT,
  created_at TEXT NOT NULL
);

CREATE TABLE payments (
  id TEXT PRIMARY KEY,
  booking_id TEXT NOT NULL REFERENCES bookings(id),
  provider TEXT NOT NULL DEFAULT 'pay_at_venue',
  external_reference TEXT,
  amount REAL NOT NULL CHECK (amount >= 0),
  currency TEXT NOT NULL,
  status TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);

CREATE TABLE audit_log (
  id TEXT PRIMARY KEY,
  actor_id TEXT REFERENCES profiles(id),
  action TEXT NOT NULL,
  entity_table TEXT NOT NULL,
  entity_id TEXT,
  details TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL
);

CREATE INDEX idx_venues_category_status ON venues(category_id, status);
CREATE INDEX idx_venue_staff_user ON venue_staff(user_id, venue_id);
CREATE INDEX idx_resources_venue ON venue_resources(venue_id, is_active);
CREATE INDEX idx_services_venue ON services(venue_id, is_active);
CREATE INDEX idx_rules_resource_day ON availability_rules(resource_id, day_of_week, is_active);
CREATE INDEX idx_exceptions_resource_time ON availability_exceptions(resource_id, starts_at, ends_at);
CREATE INDEX idx_bookings_customer_time ON bookings(customer_id, starts_at DESC);
CREATE INDEX idx_bookings_venue_time ON bookings(venue_id, starts_at DESC);
CREATE INDEX idx_bookings_status_time ON bookings(status, starts_at);
CREATE INDEX idx_booking_slots_booking ON booking_slots(booking_id);
CREATE INDEX idx_notifications_user_time ON notifications(user_id, created_at DESC);

INSERT INTO service_categories(id, slug, name, created_at) VALUES
('cat-football','football','Football',datetime('now')),
('cat-basketball','basketball','Basketball',datetime('now')),
('cat-tennis','tennis','Tennis',datetime('now')),
('cat-badminton','badminton','Badminton',datetime('now')),
('cat-gym','gym','Gym',datetime('now')),
('cat-swimming','swimming','Swimming',datetime('now'));

INSERT INTO venues(id, category_id, slug, name, description, location_name, latitude, longitude, timezone, currency, rating, status, created_at, updated_at)
VALUES ('venue-grand-slam','cat-football','grand-slam-indoor-court','Grand Slam Indoor Court','A full-sized indoor football facility.','Babesa, Thimphu',27.4389,89.6500,'Asia/Thimphu','BTN',4.8,'active',datetime('now'),datetime('now'));
INSERT INTO venue_resources(id, venue_id, name, resource_type, created_at, updated_at)
VALUES ('resource-grand-slam-main','venue-grand-slam','Main indoor pitch','pitch',datetime('now'),datetime('now'));
INSERT INTO services(id, venue_id, category_id, name, duration_minutes, price, currency, created_at, updated_at)
VALUES ('service-grand-slam-football','venue-grand-slam','cat-football','Football booking',60,1200,'BTN',datetime('now'),datetime('now'));
INSERT INTO service_resources(service_id, resource_id)
VALUES ('service-grand-slam-football','resource-grand-slam-main');
INSERT INTO availability_rules(id, resource_id, day_of_week, start_time, end_time, slot_interval_minutes)
VALUES
('rule-gs-0','resource-grand-slam-main',0,'07:00','22:00',30),
('rule-gs-1','resource-grand-slam-main',1,'07:00','22:00',30),
('rule-gs-2','resource-grand-slam-main',2,'07:00','22:00',30),
('rule-gs-3','resource-grand-slam-main',3,'07:00','22:00',30),
('rule-gs-4','resource-grand-slam-main',4,'07:00','22:00',30),
('rule-gs-5','resource-grand-slam-main',5,'07:00','22:00',30),
('rule-gs-6','resource-grand-slam-main',6,'07:00','22:00',30);
