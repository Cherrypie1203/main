-- =====================================================================
-- MSU iOrg - RESET: deletes all MSU iOrg tables, data and functions so
-- msu_iorg_supabase.sql can be run again from scratch.
--
-- Run this FIRST, then run msu_iorg_supabase.sql.
-- Login accounts (Authentication > Users) are NOT deleted; delete them
-- there too, or their profiles will be missing.
-- =====================================================================
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

DROP POLICY IF EXISTS logos_read   ON storage.objects;
DROP POLICY IF EXISTS logos_insert ON storage.objects;
DROP POLICY IF EXISTS logos_update ON storage.objects;
DROP POLICY IF EXISTS logos_delete ON storage.objects;
DROP POLICY IF EXISTS photos_files_read   ON storage.objects;
DROP POLICY IF EXISTS photos_files_insert ON storage.objects;
DROP POLICY IF EXISTS photos_files_update ON storage.objects;
DROP POLICY IF EXISTS photos_files_delete ON storage.objects;

DROP TABLE IF EXISTS campus_photos, audit_log, notifications, members,
  membership_applications, announcements, officers, org_admins,
  organizations, users, categories, roles CASCADE;

DROP FUNCTION IF EXISTS
  handle_new_user(), app_user_id(), is_osa_admin(), is_org_admin(INTEGER),
  set_date_updated(), set_date_edited(), guard_org_status(), guard_org_update(),
  approve_application(INTEGER, TEXT), reject_application(INTEGER, TEXT),
  withdraw_application(INTEGER), set_user_status(INTEGER, TEXT),
  set_user_role(INTEGER, TEXT), leave_org(INTEGER), remove_member(INTEGER),
  assign_org_admin(INTEGER, INTEGER, TEXT), remove_org_admin(INTEGER, INTEGER),
  org_member_counts(), notify_new_application(), notify_new_post()
  CASCADE;
