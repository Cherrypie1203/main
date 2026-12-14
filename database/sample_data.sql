-- =====================================================================
-- MSU iOrg - SAMPLE DATA for demos and testing.
--
-- Run AFTER msu_iorg_supabase.sql, and AFTER the sample login accounts
-- (all @example.com) were created in Authentication > Users.
-- Run it once: it stops with an error if sample data is already there.
-- To start over: run reset.sql, msu_iorg_supabase.sql, then this file
-- (the sample accounts must be recreated too).
--
-- People, applications and posts here are made up.
-- =====================================================================

-- Helpers for this session only: look up a sample user / organization
CREATE OR REPLACE FUNCTION pg_temp.u(p_name TEXT) RETURNS INTEGER LANGUAGE sql AS
  $$ SELECT user_id FROM public.users WHERE email = p_name || '@example.com' $$;
CREATE OR REPLACE FUNCTION pg_temp.o(p_acronym TEXT) RETURNS INTEGER LANGUAGE sql AS
  $$ SELECT organization_id FROM public.organizations WHERE acronym = p_acronym $$;

DO $$
BEGIN
  IF (SELECT count(*) FROM users WHERE email LIKE '%@example.com') < 15 THEN
    RAISE EXCEPTION 'The 15 sample accounts (@example.com) must be created first.';
  END IF;
  IF EXISTS (SELECT 1 FROM org_admins) OR EXISTS (SELECT 1 FROM announcements) THEN
    RAISE EXCEPTION 'Sample data (or other data) is already there. Nothing was changed.';
  END IF;
END $$;

-- The OSA Admin
UPDATE users
   SET role_id = (SELECT role_id FROM roles WHERE role_name = 'OSA Admin'),
       student_id = NULL, college = NULL
 WHERE email = 'osa.admin@example.com';

-- Org Admins (Students who manage an organization) and their memberships
INSERT INTO org_admins (user_id, organization_id, assigned_by, date_assigned)
SELECT pg_temp.u(a), pg_temp.o(b), pg_temp.u('osa.admin'), now() - interval '200 days'
  FROM (VALUES ('juan.delacruz', 'CSS'), ('sittie.mangondato', 'CAG'),
               ('norhanie.ali', 'MSA'), ('kristine.reyes', 'FEG'),
               ('jamal.pangandaman', 'ESC')) AS v(a, b);

INSERT INTO members (user_id, organization_id, date_joined)
SELECT user_id, organization_id, now() - interval '200 days' FROM org_admins;

-- Officers shown on the profiles
INSERT INTO officers (organization_id, officer_name, position, display_order)
VALUES (pg_temp.o('CSS'), 'Juan Dela Cruz', 'President', 0),
       (pg_temp.o('CSS'), 'Abdul Rahman Lucman', 'Secretary', 1),
       (pg_temp.o('CAG'), 'Sittie Mangondato', 'President', 0),
       (pg_temp.o('MSA'), 'Norhanie Ali', 'President', 0),
       (pg_temp.o('FEG'), 'Kristine Reyes', 'President', 0),
       (pg_temp.o('ESC'), 'Jamal Pangandaman', 'President', 0),
       (pg_temp.o('ESC'), 'Jerome Santiago', 'Treasurer', 1);

-- Membership applications: decided ones first, then pending ones
-- (pending ones notify the Org Admins, as in the app)
INSERT INTO membership_applications (student_user_id, organization_id, year_level, program,
  contact_number, reason_for_joining, status, reviewed_by, remark, date_submitted, date_reviewed)
VALUES
  (pg_temp.u('maria.santos'), pg_temp.o('CAG'), '2nd year', 'BSEd English', '09171234501',
   'I love traditional dance and want to perform at Cultural Night.', 'Approved',
   pg_temp.u('sittie.mangondato'), 'Welcome! Practice is on Wednesdays.', now() - interval '35 days', now() - interval '34 days'),
  (pg_temp.u('abdulrahman.lucman'), pg_temp.o('CSS'), '2nd year', 'BS Computer Science', '09171234502',
   'I build small web apps in my free time.', 'Approved',
   pg_temp.u('juan.delacruz'), NULL, now() - interval '45 days', now() - interval '44 days'),
  (pg_temp.u('jerome.santiago'), pg_temp.o('ESC'), '3rd year', 'BS Civil Engineering', '09171234503',
   'Civil engineering student, ready to help with Engineering Week.', 'Approved',
   pg_temp.u('jamal.pangandaman'), NULL, now() - interval '28 days', now() - interval '27 days'),
  (pg_temp.u('mark.villanueva'), pg_temp.o('MSA'), '2nd year', 'AB Political Science', '09171234504',
   'I want to join the weekly halaqah and outreach.', 'Approved',
   pg_temp.u('norhanie.ali'), NULL, now() - interval '30 days', now() - interval '29 days'),
  (pg_temp.u('maria.santos'), pg_temp.o('ESC'), '2nd year', 'BSEd English', '09171234501',
   'I am curious about the design challenge.', 'Rejected',
   pg_temp.u('jamal.pangandaman'), 'This organization is for Engineering students. You may join our open events!', now() - interval '20 days', now() - interval '19 days');

-- (old "X applied" alerts for already-decided applications aren't needed)
DELETE FROM notifications;

INSERT INTO membership_applications (student_user_id, organization_id, year_level, program,
  contact_number, reason_for_joining, status, reviewed_by, remark, date_submitted, date_reviewed)
VALUES
  (pg_temp.u('hannah.lim'), pg_temp.o('CSS'), '1st year', 'BS Information Technology', '09171234505',
   'I am a first-year IT student and I want to join the coding bootcamp.', 'Pending', NULL, NULL, now() - interval '1 day', NULL),
  (pg_temp.u('rohaima.usman'), pg_temp.o('CSS'), '1st year', 'BS Computer Science', '09171234506',
   'I would like to improve my programming skills and help with events.', 'Pending', NULL, NULL, now() - interval '2 days', NULL),
  (pg_temp.u('amina.macabago'), pg_temp.o('ESC'), '2nd year', 'BS Civil Engineering', '09171234507',
   'Interested in the design challenge this semester.', 'Pending', NULL, NULL, now() - interval '1 day', NULL),
  (pg_temp.u('faisal.disomangcop'), pg_temp.o('CAG'), '1st year', 'BS Hospitality Management', '09171234508',
   'I play the kulintang and would love to perform.', 'Pending', NULL, NULL, now() - interval '2 days', NULL),
  (pg_temp.u('paolo.garcia'), pg_temp.o('FEG'), '1st year', 'BSEd English', '09171234509',
   'Planning to become a teacher and want to join the reading campaigns.', 'Pending', NULL, NULL, now() - interval '3 days', NULL);

-- Approved applications become memberships
INSERT INTO members (user_id, organization_id, application_id, date_joined)
SELECT student_user_id, organization_id, application_id, date_reviewed
  FROM membership_applications WHERE status = 'Approved';

-- A few more members, so the member counts look realistic
INSERT INTO members (user_id, organization_id, date_joined)
SELECT pg_temp.u(a), pg_temp.o(b), now() - (d || ' days')::interval
  FROM (VALUES ('maria.santos', 'ABSA', 60), ('mark.villanueva', 'CSS', 90), ('jerome.santiago', 'CSS', 80),
               ('paolo.garcia', 'MSC', 50), ('hannah.lim', 'HTC', 40), ('amina.macabago', 'MSA', 70),
               ('rohaima.usman', 'AISC', 65), ('faisal.disomangcop', 'YAS', 55), ('abdulrahman.lucman', 'MSA', 120),
               ('kristine.reyes', 'SSF', 150), ('juan.delacruz', 'ESC', 140), ('sittie.mangondato', 'MSA', 160)) AS v(a, b, d);

-- Announcements and events (these also notify members, as in the app)
INSERT INTO announcements (organization_id, posted_by, post_type, title, details, event_date, venue, date_posted)
VALUES
  (NULL, pg_temp.u('osa.admin'), 'Announcement', 'Welcome to MSU iOrg',
   'The organization portal of MSU Main Campus is now live. Browse organizations and apply for membership online.',
   NULL, NULL, now() - interval '12 days'),
  (NULL, pg_temp.u('osa.admin'), 'Announcement', 'Renewal of organization recognition',
   'All student organizations must submit their renewal requirements through the Office of Student Affairs before the end of the month.',
   NULL, NULL, now() - interval '2 days'),
  (pg_temp.o('CSS'), pg_temp.u('juan.delacruz'), 'Announcement', 'Coding bootcamp registration is open',
   'Registration for the beginner web development bootcamp is now open to members.', NULL, NULL, now() - interval '5 days'),
  (pg_temp.o('CSS'), pg_temp.u('juan.delacruz'), 'Announcement', 'General assembly this Friday',
   'All members are expected to attend. We will elect committee heads for the coding bootcamp.', NULL, NULL, now() - interval '1 day'),
  (pg_temp.o('ESC'), pg_temp.u('jamal.pangandaman'), 'Announcement', 'Engineering Week committee sign-ups',
   'Sign up for the logistics, technical and documentation committees. Slots are limited.', NULL, NULL, now() - interval '3 days'),
  (pg_temp.o('CAG'), pg_temp.u('sittie.mangondato'), 'Announcement', 'Auditions for the cultural dance troupe',
   'Auditions are open to all members. Wear comfortable clothes and bring water.', NULL, NULL, now() - interval '4 days'),
  (pg_temp.o('MSA'), pg_temp.u('norhanie.ali'), 'Announcement', 'Weekly halaqah schedule',
   'Halaqah continues every Thursday after Asr. Everyone is welcome.', NULL, NULL, now() - interval '7 days'),
  (NULL, pg_temp.u('osa.admin'), 'Event', 'Organization Fair', 'Meet every recognized organization in one place.',
   date_trunc('day', now()) + interval '8 days 9 hours', 'Main Campus grounds', now() - interval '6 days'),
  (pg_temp.o('CSS'), pg_temp.u('juan.delacruz'), 'Event', 'CSS General Assembly', NULL,
   date_trunc('day', now()) + interval '3 days 16 hours', 'College lobby', now() - interval '1 day'),
  (pg_temp.o('CSS'), pg_temp.u('juan.delacruz'), 'Event', 'Beginner web development bootcamp', NULL,
   date_trunc('day', now()) + interval '10 days 13 hours', 'Computer laboratory', now() - interval '5 days'),
  (pg_temp.o('ESC'), pg_temp.u('jamal.pangandaman'), 'Event', 'Engineering Week opening', NULL,
   date_trunc('day', now()) + interval '7 days 8 hours', 'College of Engineering grounds', now() - interval '3 days'),
  (pg_temp.o('CAG'), pg_temp.u('sittie.mangondato'), 'Event', 'Cultural Night', NULL,
   date_trunc('day', now()) + interval '14 days 18 hours', 'University gymnasium', now() - interval '4 days');

-- Decision notifications for the decided applications
INSERT INTO notifications (user_id, message, link, is_read, date_created)
SELECT a.student_user_id,
       'Your application to ' || o.organization_name || ' was '
         || CASE WHEN a.status = 'Approved' THEN 'approved.' ELSE 'not approved.' END,
       'myapps', true, a.date_reviewed
  FROM membership_applications a JOIN organizations o USING (organization_id)
 WHERE a.status IN ('Approved', 'Rejected');

-- Org Admin assignment notifications
INSERT INTO notifications (user_id, message, link, is_read, date_created)
SELECT oa.user_id, 'You are now an Org Admin of ' || o.organization_name || '.', 'dash', true, oa.date_assigned
  FROM org_admins oa JOIN organizations o USING (organization_id);
