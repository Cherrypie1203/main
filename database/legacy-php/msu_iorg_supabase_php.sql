-- =====================================================================
-- MSU iOrg - Database script for Supabase (PostgreSQL 15+)
--
-- HOW TO RUN: Supabase Dashboard > SQL Editor > New query >
--             paste this whole file > Run.
--
-- Architecture: PHP talks to this database through PDO (pgsql driver).
-- The browser never talks to Supabase directly.
--
-- SECURITY NOTE (important for Supabase):
--   Supabase automatically exposes tables in the "public" schema through
--   its REST API, which anyone with your project's anon key can call.
--   Because MSU iOrg uses PHP as the backend, this script:
--     1. turns ON Row Level Security for every table with NO policies,
--        so the REST API returns nothing to anon/authenticated users, and
--     2. revokes execute on the functions from those roles.
--   PHP connects as the "postgres" role, which bypasses RLS, so your
--   PHP code still works normally. Never put the service_role key or the
--   database password in JavaScript or in a public Git repository.
--
-- Same design as msu_iorg_schema.sql (MySQL), with PostgreSQL features:
--   * partial unique indexes enforce BR-07 and BR-09
--   * CHECK constraints instead of ENUMs (easier to change later)
--   * approve_application() / reject_application() functions do the whole
--     decision in one atomic step (BR-06, BR-09, FR-019 - FR-021)
-- =====================================================================

-- Changes in v2 (to match the UI prototype):
--   * users: first_name + last_name instead of full_name
--   * organizations: acronym, college, adviser, founded_year, meeting_schedule
--   * announcements: organization_id may be NULL (campus-wide OSA posts),
--     details optional for Events, date_edited added
--   * categories: 'Service' added
--
-- Optional: start clean (uncomment to re-run from scratch; deletes data)
-- DROP TABLE IF EXISTS audit_log, notifications, members,
--   membership_applications, announcements, officers, org_admins,
--   organizations, users, categories, roles CASCADE;

-- ---------------------------------------------------------------------
-- ROLES  (Student, OSA Admin). Org Admin rights live in ORG_ADMINS.
-- ---------------------------------------------------------------------
CREATE TABLE roles (
  role_id    SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  role_name  VARCHAR(30) NOT NULL UNIQUE
);

-- ---------------------------------------------------------------------
-- CATEGORIES
-- ---------------------------------------------------------------------
CREATE TABLE categories (
  category_id    SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  category_name  VARCHAR(50) NOT NULL UNIQUE
);

-- ---------------------------------------------------------------------
-- USERS
-- ---------------------------------------------------------------------
CREATE TABLE users (
  user_id               INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  role_id               SMALLINT     NOT NULL REFERENCES roles (role_id),
  first_name            VARCHAR(75)  NOT NULL,
  last_name             VARCHAR(75)  NOT NULL,
  student_id            VARCHAR(20)  UNIQUE,              -- NULL for OSA staff
  college               VARCHAR(100),
  email                 VARCHAR(150) NOT NULL,
  password_hash         VARCHAR(255) NOT NULL,            -- from PHP password_hash()
  must_change_password  BOOLEAN      NOT NULL DEFAULT FALSE,
  status                VARCHAR(10)  NOT NULL DEFAULT 'Active'
                        CHECK (status IN ('Active','Inactive')),
  privacy_consent_at    TIMESTAMPTZ,                      -- RA 10173 consent
  date_registered       TIMESTAMPTZ  NOT NULL DEFAULT now(),
  last_login_at         TIMESTAMPTZ,
  failed_login_count    SMALLINT     NOT NULL DEFAULT 0,
  locked_until          TIMESTAMPTZ,                      -- NFR-002.6
  CHECK (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$')
);
-- Email is unique regardless of upper/lower case (BR-05)
CREATE UNIQUE INDEX uq_users_email_lower ON users (lower(email));
CREATE INDEX idx_users_role_status ON users (role_id, status);
CREATE INDEX idx_users_name ON users (lower(last_name), lower(first_name));

-- ---------------------------------------------------------------------
-- ORGANIZATIONS
-- ---------------------------------------------------------------------
CREATE TABLE organizations (
  organization_id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  category_id              SMALLINT     NOT NULL REFERENCES categories (category_id),
  organization_name        VARCHAR(150) NOT NULL,
  acronym                  VARCHAR(10),
  college                  VARCHAR(100) NOT NULL DEFAULT 'University-wide',
  adviser                  VARCHAR(150),
  founded_year             SMALLINT CHECK (founded_year BETWEEN 1900 AND 2100),
  meeting_schedule         VARCHAR(100),
  description              TEXT         NOT NULL,
  mission_vision           TEXT,
  logo_path                VARCHAR(255),    -- file name or Supabase Storage path
  contact_details          VARCHAR(255),
  membership_requirements  TEXT,
  status                   VARCHAR(10)  NOT NULL DEFAULT 'Active'
                           CHECK (status IN ('Active','Inactive')),
  submission_status        VARCHAR(10)  NOT NULL DEFAULT 'Open'
                           CHECK (submission_status IN ('Open','Closed')),
  date_created             TIMESTAMPTZ  NOT NULL DEFAULT now(),
  date_updated             TIMESTAMPTZ
);
CREATE UNIQUE INDEX uq_org_name_lower ON organizations (lower(organization_name));  -- BR-15
CREATE INDEX idx_org_status_category ON organizations (status, category_id);
CREATE INDEX idx_org_college ON organizations (college);

-- keep date_updated current automatically
CREATE FUNCTION set_date_updated() RETURNS trigger
LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
  NEW.date_updated := now();
  RETURN NEW;
END $$;

CREATE TRIGGER trg_org_date_updated
  BEFORE UPDATE ON organizations
  FOR EACH ROW EXECUTE FUNCTION set_date_updated();

-- ---------------------------------------------------------------------
-- ORG_ADMINS  (a Student can administer an organization)
-- ---------------------------------------------------------------------
CREATE TABLE org_admins (
  user_id          INTEGER     NOT NULL REFERENCES users (user_id),
  organization_id  INTEGER     NOT NULL REFERENCES organizations (organization_id),
  assigned_by      INTEGER     NOT NULL REFERENCES users (user_id),
  date_assigned    TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, organization_id)
);
CREATE INDEX idx_org_admins_org ON org_admins (organization_id);

-- ---------------------------------------------------------------------
-- OFFICERS  (display records only)
-- ---------------------------------------------------------------------
CREATE TABLE officers (
  officer_id       INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  organization_id  INTEGER      NOT NULL REFERENCES organizations (organization_id) ON DELETE CASCADE,
  officer_name     VARCHAR(150) NOT NULL,
  position         VARCHAR(100) NOT NULL,
  display_order    SMALLINT     NOT NULL DEFAULT 0
);
CREATE INDEX idx_officers_org_order ON officers (organization_id, display_order);

-- ---------------------------------------------------------------------
-- ANNOUNCEMENTS  (announcements and events)
-- ---------------------------------------------------------------------
CREATE TABLE announcements (
  announcement_id  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  organization_id  INTEGER      REFERENCES organizations (organization_id),   -- NULL = campus-wide (OSA)
  posted_by        INTEGER      NOT NULL REFERENCES users (user_id),
  post_type        VARCHAR(12)  NOT NULL CHECK (post_type IN ('Announcement','Event')),
  title            VARCHAR(200) NOT NULL,
  details          TEXT,
  event_date       TIMESTAMPTZ,
  venue            VARCHAR(200),
  date_posted      TIMESTAMPTZ  NOT NULL DEFAULT now(),
  date_edited      TIMESTAMPTZ,
  -- an Announcement needs details
  CONSTRAINT chk_announcement_details CHECK (post_type = 'Event' OR details IS NOT NULL),
  -- BR-12: an Event must have a date and a venue
  CONSTRAINT chk_event_fields CHECK (
    post_type = 'Announcement' OR (event_date IS NOT NULL AND venue IS NOT NULL)
  )
);
CREATE INDEX idx_ann_org_posted ON announcements (organization_id, date_posted DESC);
CREATE INDEX idx_ann_upcoming_events ON announcements (event_date) WHERE post_type = 'Event';

-- ---------------------------------------------------------------------
-- MEMBERSHIP_APPLICATIONS
-- ---------------------------------------------------------------------
CREATE TABLE membership_applications (
  application_id      INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  student_user_id     INTEGER      NOT NULL REFERENCES users (user_id),
  organization_id     INTEGER      NOT NULL REFERENCES organizations (organization_id),
  reviewed_by         INTEGER      REFERENCES users (user_id),
  year_level          VARCHAR(20)  NOT NULL,
  program             VARCHAR(100) NOT NULL,
  contact_number      VARCHAR(20)  NOT NULL,
  reason_for_joining  TEXT         NOT NULL,
  status              VARCHAR(10)  NOT NULL DEFAULT 'Pending'
                      CHECK (status IN ('Pending','Approved','Rejected','Withdrawn')),
  remark              VARCHAR(500),
  date_submitted      TIMESTAMPTZ  NOT NULL DEFAULT now(),
  date_reviewed       TIMESTAMPTZ
);
-- BR-07: only ONE Pending application per student per organization.
-- Old Approved/Rejected/Withdrawn rows are not affected.
CREATE UNIQUE INDEX uq_one_pending_per_org
  ON membership_applications (student_user_id, organization_id)
  WHERE status = 'Pending';
CREATE INDEX idx_app_org_status ON membership_applications (organization_id, status, date_submitted);
CREATE INDEX idx_app_student ON membership_applications (student_user_id, date_submitted DESC);

-- ---------------------------------------------------------------------
-- MEMBERS
-- ---------------------------------------------------------------------
CREATE TABLE members (
  member_id        INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id          INTEGER     NOT NULL REFERENCES users (user_id),
  organization_id  INTEGER     NOT NULL REFERENCES organizations (organization_id),
  application_id   INTEGER     NOT NULL UNIQUE REFERENCES membership_applications (application_id),
  status           VARCHAR(10) NOT NULL DEFAULT 'Active'
                   CHECK (status IN ('Active','Removed','Left')),
  date_joined      TIMESTAMPTZ NOT NULL DEFAULT now(),
  date_removed     TIMESTAMPTZ
);
-- BR-09: only ONE Active membership per student per organization.
CREATE UNIQUE INDEX uq_one_active_membership
  ON members (user_id, organization_id)
  WHERE status = 'Active';
CREATE INDEX idx_members_org_status ON members (organization_id, status);

-- ---------------------------------------------------------------------
-- NOTIFICATIONS
-- ---------------------------------------------------------------------
CREATE TABLE notifications (
  notification_id  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id          INTEGER      NOT NULL REFERENCES users (user_id),
  message          VARCHAR(255) NOT NULL,
  link             VARCHAR(255),
  is_read          BOOLEAN      NOT NULL DEFAULT FALSE,
  date_created     TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX idx_notif_user_unread ON notifications (user_id, is_read, date_created DESC);

-- ---------------------------------------------------------------------
-- AUDIT_LOG
-- ---------------------------------------------------------------------
CREATE TABLE audit_log (
  log_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  actor_id     INTEGER      NOT NULL REFERENCES users (user_id),
  action       VARCHAR(50)  NOT NULL,    -- e.g. 'USER_DEACTIVATE', 'APP_APPROVE'
  target_type  VARCHAR(30)  NOT NULL,    -- e.g. 'user', 'organization', 'application'
  target_id    INTEGER      NOT NULL,
  details      VARCHAR(500),
  ip_address   INET,
  created_at   TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX idx_audit_target ON audit_log (target_type, target_id);
CREATE INDEX idx_audit_actor ON audit_log (actor_id, created_at);

-- =====================================================================
-- DECISION FUNCTIONS (FR-019, FR-020, FR-021, BR-04, BR-06, BR-09)
-- Each runs as one transaction: if any step fails, nothing is saved.
-- Called from PHP:  SELECT approve_application(:app_id, :reviewer_id, :remark);
-- Returns TRUE on success, FALSE if the application was not Pending
-- (already decided by someone else) or the reviewer is not an admin of
-- that organization.
-- =====================================================================
CREATE FUNCTION approve_application(p_app_id INTEGER, p_reviewer_id INTEGER, p_remark TEXT DEFAULT NULL)
RETURNS BOOLEAN
LANGUAGE plpgsql SET search_path = public AS $$
DECLARE
  v_app membership_applications%ROWTYPE;
  v_org_name TEXT;
BEGIN
  UPDATE membership_applications a
     SET status = 'Approved', reviewed_by = p_reviewer_id,
         remark = p_remark, date_reviewed = now()
   WHERE a.application_id = p_app_id
     AND a.status = 'Pending'
     AND EXISTS (SELECT 1 FROM org_admins oa
                  WHERE oa.user_id = p_reviewer_id
                    AND oa.organization_id = a.organization_id)
  RETURNING * INTO v_app;

  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;

  INSERT INTO members (user_id, organization_id, application_id)
  VALUES (v_app.student_user_id, v_app.organization_id, v_app.application_id);

  SELECT organization_name INTO v_org_name
    FROM organizations WHERE organization_id = v_app.organization_id;

  INSERT INTO notifications (user_id, message, link)
  VALUES (v_app.student_user_id,
          'Your application to ' || v_org_name || ' was approved.',
          'my-applications.php');

  INSERT INTO audit_log (actor_id, action, target_type, target_id, details)
  VALUES (p_reviewer_id, 'APP_APPROVE', 'application', p_app_id, p_remark);

  RETURN TRUE;
END $$;

CREATE FUNCTION reject_application(p_app_id INTEGER, p_reviewer_id INTEGER, p_remark TEXT DEFAULT NULL)
RETURNS BOOLEAN
LANGUAGE plpgsql SET search_path = public AS $$
DECLARE
  v_app membership_applications%ROWTYPE;
  v_org_name TEXT;
BEGIN
  UPDATE membership_applications a
     SET status = 'Rejected', reviewed_by = p_reviewer_id,
         remark = p_remark, date_reviewed = now()
   WHERE a.application_id = p_app_id
     AND a.status = 'Pending'
     AND EXISTS (SELECT 1 FROM org_admins oa
                  WHERE oa.user_id = p_reviewer_id
                    AND oa.organization_id = a.organization_id)
  RETURNING * INTO v_app;

  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;

  SELECT organization_name INTO v_org_name
    FROM organizations WHERE organization_id = v_app.organization_id;

  INSERT INTO notifications (user_id, message, link)
  VALUES (v_app.student_user_id,
          'Your application to ' || v_org_name || ' was not approved.',
          'my-applications.php');

  INSERT INTO audit_log (actor_id, action, target_type, target_id, details)
  VALUES (p_reviewer_id, 'APP_REJECT', 'application', p_app_id, p_remark);

  RETURN TRUE;
END $$;

-- =====================================================================
-- LOCK DOWN SUPABASE'S PUBLIC REST API (see note at the top)
-- =====================================================================
ALTER TABLE roles                   ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories              ENABLE ROW LEVEL SECURITY;
ALTER TABLE users                   ENABLE ROW LEVEL SECURITY;
ALTER TABLE organizations           ENABLE ROW LEVEL SECURITY;
ALTER TABLE org_admins              ENABLE ROW LEVEL SECURITY;
ALTER TABLE officers                ENABLE ROW LEVEL SECURITY;
ALTER TABLE announcements           ENABLE ROW LEVEL SECURITY;
ALTER TABLE membership_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE members                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications           ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_log               ENABLE ROW LEVEL SECURITY;

REVOKE EXECUTE ON FUNCTION approve_application(INTEGER, INTEGER, TEXT) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION reject_application(INTEGER, INTEGER, TEXT)  FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION set_date_updated()                          FROM PUBLIC;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    REVOKE EXECUTE ON FUNCTION approve_application(INTEGER, INTEGER, TEXT) FROM anon, authenticated;
    REVOKE EXECUTE ON FUNCTION reject_application(INTEGER, INTEGER, TEXT)  FROM anon, authenticated;
    REVOKE EXECUTE ON FUNCTION set_date_updated()                          FROM anon, authenticated;
  END IF;
END $$;

-- =====================================================================
-- SEED DATA
-- =====================================================================
INSERT INTO roles (role_name) VALUES ('Student'), ('OSA Admin');

INSERT INTO categories (category_name)
VALUES ('Academic'), ('Cultural'), ('Religious'), ('Sports'), ('Service');

-- First OSA Admin. Temporary password: ChangeMe123!
-- must_change_password forces a new password at first login.
-- Change the email to the real OSA address before running.
INSERT INTO users (role_id, first_name, last_name, email, password_hash, must_change_password)
VALUES (
  (SELECT role_id FROM roles WHERE role_name = 'OSA Admin'),
  'OSA', 'Administrator',
  'osa.admin@example.edu.ph',
  '$2y$12$dro.E3/6ZEEsgckGveEIQu8BnqyMILDJ/JdYD36z6LG/fRehJdKcG',
  TRUE
);
