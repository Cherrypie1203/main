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
| Backend | PHP 8.4 (PDO with the `pgsql` driver) |
| Database | PostgreSQL, hosted on Supabase (Singapore region) |
| Local server | PHP built-in server (`php -S`) or Laragon |
| IDE | Visual Studio Code |
| Version control | Git + GitHub |

The app runs on **localhost**. Only the database is in the cloud (Supabase), so **you need an internet connection** to run it.

---

## Requirements

- **PHP 8.4** or later, with the `pdo_pgsql` and `pgsql` extensions enabled
- **Git**
- **Visual Studio Code**
- Access to the team's **Supabase project** (ask the project lead to invite you)

### Recommended VS Code extensions

- PHP Intelephense
- SQLTools + SQLTools PostgreSQL/Cockroach Driver
- PHP Debug (requires Xdebug)
- DotENV
- GitLens

---

## Setup

### 1. Clone the repository

```bash
git clone https://github.com/YOUR-TEAM/msu-iorg.git
cd msu-iorg
code .
```

### 2. Enable PostgreSQL in PHP

Open your `php.ini` and remove the `;` at the start of these lines:

```ini
extension=pdo_pgsql
extension=pgsql
```

If you use Laragon, go to **Menu → PHP → Extensions** and tick `pdo_pgsql` and `pgsql` instead.

Check that it worked:

```bash
php -m | findstr pgsql      # Windows
php -m | grep pgsql         # macOS / Linux
```

You should see `pdo_pgsql` and `pgsql`.

### 3. Set up the database (project lead only, once)

1. Create a project at [supabase.com](https://supabase.com) and choose the **Singapore** region. Save the database password.
2. Open **SQL Editor → New query**, paste the contents of `database/msu_iorg_supabase.sql`, and click **Run**.
3. Invite the other members under **Project Settings → Team**.

Before running the script, change the OSA Admin email near the bottom of the file.

### 4. Create your `.env` file (every member)

```bash
cp .env.example .env        # macOS / Linux
copy .env.example .env      # Windows
```

In Supabase, click **Connect → Session pooler** and copy the values into `.env`:

```env
DB_HOST=aws-0-ap-southeast-1.pooler.supabase.com
DB_PORT=5432
DB_NAME=postgres
DB_USER=postgres.YOUR_PROJECT_REF
DB_PASS=YOUR_DATABASE_PASSWORD
DB_SSLMODE=require
```

> Use the **Session pooler**, not "Direct connection". The direct connection needs IPv6, which most home and campus networks do not have.

### 5. Run the app

From the project folder, in the VS Code terminal:

```bash
php -S localhost:8000
```

Open <http://localhost:8000/test-connection.php>. If you see the four categories (Academic, Cultural, Religious, Sports), the setup works. **Delete `test-connection.php` after the first successful test.**

### 6. First login

| Email | Temporary password |
|---|---|
| The OSA Admin email you set in the SQL script | `ChangeMe123!` |

The system asks for a new password on first login.

---

## Suggested Folder Structure

```
msu-iorg/
├── .env                  # your local secrets (NOT committed)
├── .env.example          # template for .env
├── .gitignore
├── README.md
├── db.php                # database connection (PDO)
├── index.php             # organization directory (public)
├── assets/
│   ├── css/
│   ├── js/
│   └── img/
├── uploads/logos/        # organization logos (server-generated names)
├── includes/             # header, footer, auth checks, CSRF helpers
├── auth/                 # UC01–UC02: register, login, logout
├── discovery/            # UC03–UC06: directory, profile, announcements
├── applications/         # UC07–UC08: apply, my applications
├── org-admin/            # UC09–UC12: profile, posts, reviews, members
├── osa-admin/            # UC13–UC14: organizations, user accounts
├── notifications/        # FR-031
└── database/
    └── msu_iorg_supabase.sql
```

The module folders follow Section 2.2 of the SRD (NFR-005.1).

---

## Database Overview

11 tables: `roles`, `categories`, `users`, `organizations`, `org_admins`, `officers`, `announcements`, `membership_applications`, `members`, `notifications`, `audit_log`.

Rules enforced by the database itself:

| Rule | How |
|---|---|
| One Pending application per student per org (BR-07) | Partial unique index `uq_one_pending_per_org` |
| One Active membership per student per org (BR-09) | Partial unique index `uq_one_active_membership` |
| Unique email, ignoring case (BR-05) | Unique index on `lower(email)` |
| Unique organization name (BR-15) | Unique index on `lower(organization_name)` |
| An Event needs a date and venue (BR-12) | Check constraint `chk_event_fields` |

### Approving or rejecting an application

Always use the database functions. They save the decision, create the membership, notify the student and write the audit log in **one transaction**:

```php
$stmt = $pdo->prepare('SELECT approve_application(?, ?, ?)');
$stmt->execute([$applicationId, $_SESSION['user_id'], $remark]);

if (!$stmt->fetchColumn()) {
    // Already decided, or this user is not an admin of that organization
}
```

`reject_application(?, ?, ?)` works the same way.

---

## Coding Rules (from SRD NFR-002)

- **SQL:** always use prepared statements (`$pdo->prepare()` + `execute()`). Never put user input directly in a query string.
- **Output:** escape everything shown on a page with `htmlspecialchars()`.
- **Passwords:** use `password_hash()` and `password_verify()` only.
- **Login:** call `session_regenerate_id(true)` after a successful login.
- **Forms:** every POST form needs a CSRF token, and every token must be checked on the server.
- **Access:** check the user's role and organization **on the server** for every request. Hiding a menu item is not enough.
- **Uploads:** logos must be PNG, JPG or WEBP, at most 2 MB, and saved with a server-generated file name.
- **Errors:** log technical details with `error_log()` and show users a friendly message.

---

## Git Workflow

1. Never commit directly to `main`.
2. Create a branch per feature: `git checkout -b feature/uc07-submit-application`
3. Commit often, with clear messages: `git commit -m "UC07: block duplicate pending applications"`
4. Push and open a **Pull Request**. Another member reviews it before merging.
5. Pull the latest `main` before starting new work: `git pull origin main`

**Never commit `.env`.** It contains the database password. It is already listed in `.gitignore`.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `could not find driver` | `pdo_pgsql` is not enabled. See step 2. |
| `Missing .env file` | Copy `.env.example` to `.env`. See step 4. |
| `Cannot connect to the database` | Check your internet, the values in `.env`, and that you used the **Session pooler**. |
| Connection times out | The Supabase project may be **paused** after a week without activity. Open the Supabase dashboard and click **Resume project**. |
| `password authentication failed` | Wrong `DB_PASS`, or `DB_USER` is missing the `.YOUR_PROJECT_REF` part. |
| Port 8000 already in use | Run `php -S localhost:8080` instead. |

---

## Before a Demo or Defense

- [ ] Open the Supabase dashboard and make sure the project is **not paused**
- [ ] Have a mobile hotspot ready in case campus Wi-Fi fails
- [ ] Prepare sample data: organizations, a student account, an Org Admin account
- [ ] Run `php -S localhost:8000` and test the main flow: register → apply → approve
