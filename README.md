# MSU iOrg

A web-based platform for campus organization discovery and membership applications at Mindanao State University – Main Campus.

Built for **CCC181 – Applications Development and Emerging Technologies**.

**Team:** Hassan, Nabil P. · Hassan, Nabilah P. · Dorotayo, Angelyn · Radiamoda, Jehan Fatmah
**Instructor:** Mr. Anuar Rakim

---

## Tech Stack

| Layer | Technology |
|---|---|
| Frontend | HTML5, CSS3, JavaScript, Bootstrap 5 |
| Backend | None. The browser talks to Supabase directly with [supabase-js](https://supabase.com/docs/reference/javascript) |
| Database | PostgreSQL, hosted on Supabase (Sydney region) |
| Login | Supabase Auth (email + password) |
| Security | Row Level Security (RLS) policies in the database |
| Local server | Any static file server: VS Code **Live Server**, or `npx serve` |
| IDE | Visual Studio Code |
| Version control | Git + GitHub |

There is **no PHP**. The app is a single page (`index.html` + `assets/js/app.js`) of plain HTML and JavaScript. The database is in the cloud (Supabase), so **you need an internet connection** to run the app.

---

## UI Prototype

`prototype/msu-iorg.html` is the original clickable, front-end-only prototype of every screen (UC01–UC14). The real app (`index.html`) uses the same screens with the Supabase database. Open it directly in a browser; no server or database is needed. Data is saved in the browser's localStorage, so it is **for demos and UI reference only**.

| Demo account | Email | Password |
|---|---|---|
| Student | student@msu.edu | student123 |
| Org Admin | officer@msu.edu | officer123 |
| OSA Admin | admin@msu.edu | admin123 |

Other sample users log in with `password123`. Use **Manage orgs → Reset demo** to restore the sample data.

The prototype's demo accounts don't exist in the real app; register real accounts there.

---

## Requirements

- **Git**
- **Visual Studio Code**, with the **Live Server** extension (or Node.js, for `npx serve`)
- Access to the team's **Supabase project** (ask the project lead to invite you)

---

## Setup

### 1. Clone the repository

```bash
git clone https://github.com/Cherrypie1203/main.git
cd main
code .
```

### 2. Set up the database (project lead only, once)

1. In Supabase, open **SQL Editor → New query**, paste the contents of `database/msu_iorg_supabase.sql`, and click **Run**. It creates the tables, security rules, the logo storage bucket and 14 sample organizations.
2. **Turn off email confirmation** (recommended for development): **Authentication → Sign In / Providers → Email**, switch off **Confirm email**, and save. Supabase's built-in email service only sends a few emails per hour, so with confirmation on, most sign-ups get stuck.
   If you keep it on, set **Authentication → URL Configuration → Site URL** to the address you run the app on (for example `http://localhost:5500`).
3. Create the first OSA Admin: open the app, register an account with the OSA email, then run the `UPDATE users ...` statement from the comment at the bottom of the SQL file.
4. Invite the other members under **Project Settings → Team**.

> **Re-running the script?** Run `database/reset.sql` first. This deletes all data.

**Updating an existing database:** scripts named `database/update_NNN_*.sql` add features to a database that was set up with an older `msu_iorg_supabase.sql`. Run each one once, in order. A fresh install doesn't need them.

| Update | Adds |
|---|---|
| `update_001_campus_photos.sql` | Campus photo gallery the OSA Admin can add to, edit and delete |

**Sample data (optional):** `database/sample_data.sql` fills the app with made-up Org Admins, members, applications and posts for demos. It needs the 15 sample `@example.com` login accounts to exist first (see the comment at the top of the file).

### 3. Run the app

Open the project folder in VS Code, right-click `index.html` and choose **Open with Live Server**. Or, from the terminal:

```bash
npx serve -l 5500 .
```

and open <http://localhost:5500/>. You should see the home page with the sample organizations.

If something is wrong, open <http://localhost:5500/test-connection.html>: it shows the five categories (Academic, Cultural, Religious, Sports, Service) when the database connection works.

Pages must be opened through the server (`http://localhost...`), not by double-clicking the file.

### 4. Try the main flow

1. **Register** a student account (Student A) and a second one (Student B).
2. Log in as the **OSA Admin** → **Manage orgs** → **Assign an Org Admin**: make Student B the Org Admin of an organization.
3. Log in as **Student A** → **Organizations** → open that organization → **Apply for membership**.
4. Log in as **Student B** → **Applications** → **Approve**. Student A gets a notification and becomes a member.

### Opening it from another device

The app is plain HTML, so any device can open it while Live Server runs on your laptop:

- **Same Wi-Fi:** use your laptop's IPv4 address (run `ipconfig`), e.g. `http://192.168.0.97:5500/`. The Wi-Fi must be set to **Private** in Windows, and Windows Firewall must allow Live Server.
- **Any network:** in VS Code open the **Ports** tab → **Forward a Port** → `5500` → set **Port Visibility** to **Public**, and share the forwarded address.

---

## Using Supabase in a page

Every page loads the library and the shared client:

```html
<script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"></script>
<script src="/assets/js/supabase-client.js"></script>
```

Then use the global `sb`:

```js
// UC01: register. The profile fields go in options.data; a database
// trigger copies them into the users table.
const { error } = await sb.auth.signUp({
  email, password,
  options: { data: { first_name, last_name, student_id, college, privacy_consent: true } }
});

// UC02: log in / log out
await sb.auth.signInWithPassword({ email, password });
await sb.auth.signOut();

// UC03: read the directory (works without logging in)
const { data: orgs } = await sb.from('organizations')
  .select('organization_id, organization_name, acronym, categories(category_name)')
  .order('organization_name');

// UC07: apply. student_user_id is filled in automatically.
await sb.from('membership_applications').insert({
  organization_id, year_level, program, contact_number, reason_for_joining
});
```

### Keys

| Key | Where it goes |
|---|---|
| Publishable key (`sb_publishable_...`) | `assets/js/supabase-client.js`. Safe to publish. |
| Secret key (`sb_secret_...`) | **Only** in your local `.env`. It ignores every security rule. Never in HTML, JavaScript or Git. |

---

## Suggested Folder Structure

```
msu-iorg/
├── .env                  # secret key, reference only (NOT committed)
├── .env.example          # template for .env
├── .gitignore
├── README.md
├── index.html            # the app (all screens, UC01–UC14)
├── test-connection.html  # setup check
├── docs/                 # SRD and other project documents
├── prototype/
│   └── msu-iorg.html     # clickable UI prototype (localStorage demo)
├── assets/
│   ├── css/style.css     # all styles
│   ├── js/
│   │   ├── supabase-client.js   # Supabase URL + publishable key
│   │   └── app.js               # screens, data loading and actions
│   └── img/
├── includes/             # shared header/footer snippets
├── auth/                 # UC01–UC02: register, login, logout
├── discovery/            # UC03–UC06: directory, profile, announcements
├── applications/         # UC07–UC08: apply, my applications
├── org-admin/            # UC09–UC12: profile, posts, reviews, members
├── osa-admin/            # UC13–UC14: organizations, user accounts
├── notifications/        # FR-031
└── database/
    ├── msu_iorg_supabase.sql
    └── legacy-php/       # old PHP-era script, for reference
```

The module folders follow Section 2.2 of the SRD (NFR-005.1); the app currently lives in `app.js`, grouped by the same use cases. Organization logos go in the Supabase Storage bucket `org-logos`, so the `uploads/` folder is no longer needed.

---

## Database Overview

11 tables: `roles`, `categories`, `users`, `organizations`, `org_admins`, `officers`, `announcements`, `membership_applications`, `members`, `notifications`, `audit_log`.

Notes:
- Passwords are stored by Supabase Auth, not in `users`. `users.auth_id` links each profile to its login.
- `users` stores `first_name` and `last_name` separately.
- An `announcements` row with `organization_id = NULL` is a campus-wide post by the OSA.
- `org_admins` links a Student account to the organization(s) they manage; Org Admins keep the Student role.

Rules enforced by the database itself:

| Rule | How |
|---|---|
| One Pending application per student per org (BR-07) | Partial unique index `uq_one_pending_per_org` |
| One Active membership per student per org (BR-09) | Partial unique index `uq_one_active_membership` |
| Unique email, ignoring case (BR-05) | Unique index on `lower(email)` |
| Unique organization name (BR-15) | Unique index on `lower(organization_name)` |
| An Announcement needs details | Check constraint `chk_announcement_details` |
| An Event needs a date and venue (BR-12) | Check constraint `chk_event_fields` |

### Who can do what (RLS)

Security lives in the database. Hiding a button in the page is **not** protection: anyone can open the browser console and call Supabase with the publishable key. The RLS policies decide what each request may do:

| Who | Can |
|---|---|
| Anyone (not logged in) | Read categories, active organizations, officers, announcements |
| Student | Read and edit their own profile (name, student ID, college); apply to open organizations; see their own applications, memberships and notifications |
| Org Admin | Everything a Student can, plus: edit their organization (not its status), manage its officers and posts, see and decide its applications, remove members |
| OSA Admin | Read everything, create organizations, change any organization's status, assign Org Admins, post campus-wide, (de)activate accounts, read the audit log |

A student can't change their own role or status, and nobody can edit the audit log from the browser.

### Actions with several steps

Approve, reject, withdraw and (de)activate run as database functions, so every step is saved in **one transaction**. The signed-in user is the actor; it is never passed in.

```js
const { data: ok, error } = await sb.rpc('approve_application',
  { p_app_id: applicationId, p_remark: remark });
if (!ok) {
  // Already decided, or you are not an admin of that organization
}
```

| Function | Who | Parameters |
|---|---|---|
| `approve_application` | Org Admin | `p_app_id`, `p_remark` (optional) |
| `reject_application` | Org Admin | `p_app_id`, `p_remark` (optional) |
| `withdraw_application` | The applicant | `p_app_id` |
| `leave_org` | The member | `p_member_id` |
| `remove_member` | Org Admin | `p_member_id` |
| `assign_org_admin` | OSA Admin | `p_user_id`, `p_org_id`, `p_position` (optional) |
| `remove_org_admin` | OSA Admin | `p_user_id`, `p_org_id` |
| `set_user_status` | OSA Admin | `p_user_id`, `p_status` (`'Active'` or `'Inactive'`) |
| `set_user_role` | OSA Admin | `p_user_id`, `p_role` (`'Student'` or `'OSA Admin'`) |
| `org_member_counts` | Anyone | none (member counts for the directory) |

Notifications are created by the database: when a student applies (to the org's admins), when a post goes up (to members, or everyone for campus-wide posts), and by the functions above.

---

## Coding Rules (from SRD NFR-002)

- **Output:** put user text on the page with `textContent`, never `innerHTML`, so it can't inject HTML or scripts.
- **Access:** every rule must be enforced by an RLS policy or a database function. Page checks are for convenience only.
- **Secrets:** only the publishable key goes in front-end code.
- **Uploads:** logos go to Supabase Storage. Allow PNG, JPG or WEBP, at most 2 MB, and use a generated file name.
- **Errors:** check `error` after every Supabase call; log it with `console.error()` and show users a friendly message.

---

## Git Workflow

1. Never commit directly to `main`.
2. Create a branch per feature: `git checkout -b feature/uc07-submit-application`
3. Commit often, with clear messages: `git commit -m "UC07: block duplicate pending applications"`
4. Push and open a **Pull Request**. Another member reviews it before merging.
5. Pull the latest `main` before starting new work: `git pull origin main`

**Never commit `.env`.** It contains the secret key. It is already listed in `.gitignore`.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `Could not find the table 'public.categories'` | The SQL script hasn't been run. See setup step 2. |
| `permission denied for table ...` | That role isn't allowed to do this. Check you're logged in and that the RLS table above allows it. |
| `new row violates row-level security policy` | The insert or update breaks a rule, e.g. applying to a Closed organization. |
| Sign-up fails with `Database error saving new user` | The profile trigger failed, e.g. the student ID is already registered. |
| Registered but can't log in ("confirm your email") | Email confirmation is on. Click the link in the email, or turn it off (setup step 2). In **Authentication → Users** you can also confirm a user by hand. |
| `email rate limit exceeded` | Supabase's built-in email sender allows only a few emails per hour. Turn off email confirmation (setup step 2). |
| Request times out | The Supabase project may be **paused** after a week without activity. Open the dashboard and click **Resume project**. |
| Nothing loads when opening the file directly | Open it through Live Server or `npx serve`, not `file://`. |

---

## Before a Demo or Defense

- [ ] Open the Supabase dashboard and make sure the project is **not paused**
- [ ] Have a mobile hotspot ready in case campus Wi-Fi fails
- [ ] Prepare sample data: organizations, a student account, an Org Admin account
- [ ] Start Live Server and test the main flow: register → apply → approve
