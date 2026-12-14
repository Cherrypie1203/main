// supabase-client.js - one shared Supabase client for every page.
//
// Load it after the supabase-js library:
//   <script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"></script>
//   <script src="/assets/js/supabase-client.js"></script>
// then use the global `sb`, e.g.
//   const { data, error } = await sb.from('organizations').select('*');
//
// The PUBLISHABLE key is meant to be public: it can only do what the
// RLS policies in database/msu_iorg_supabase.sql allow.
// NEVER put the SECRET key or the database password in this file.

const SUPABASE_URL = 'https://qftuqgzirnxzlctmexzi.supabase.co';
const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_mBQ0_gXklg6FPV7aYkDc1A_O7SK7gUh';

window.sb = window.supabase.createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY);
