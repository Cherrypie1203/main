// MSU iOrg - single-page app. Screens come from the UI prototype;
// data comes from Supabase (see database/msu_iorg_supabase.sql).
'use strict';

const LINKS = {
  site: 'https://www.msumain.edu.ph',
  about: 'https://msumain.edu.ph/about-us/',
  overview: 'https://www.msumain.edu.ph/university-overview',
  system: 'https://www.msumain.edu.ph/msusys/',
  mandate: 'https://www.msumain.edu.ph/?p=6830',
  admissions: 'https://www.msumain.edu.ph/admissionsoffice/',
  museum: 'https://msumain.edu.ph/?p=10295'
};
const YEAR_LEVELS = ['1st year', '2nd year', '3rd year', '4th year', '5th year'];
const PROGRAMS = ['BS Information Technology', 'BS Computer Science', 'BS Accountancy', 'BS Civil Engineering', 'BS Agriculture',
  'BSEd English', 'BS Biology', 'BS Fisheries', 'BS Hospitality Management', 'AB Political Science'];
const PHOTOS = [
  {file:'photos/lake-lanao.jpg', art:'lake', title:'Lake Lanao from campus', cap:'The campus overlooks Lake Lanao, the second largest lake in the Philippines.'},
  {file:'photos/golf-course.jpg', art:'golf', title:'MSU golf course', cap:'The 18-hole course has views of the lake and Mount Ragang, the "Sleeping Lady".'},
  {file:'photos/main-library.jpg', art:'library', title:'University Main Library', cap:'The Main Library, with Lake Lanao visible beyond it.'},
  {file:'photos/aga-khan-museum.jpg', art:'museum', title:'Aga Khan Museum', cap:'The longest running and largest museum in Lanao del Sur.'},
  {file:'photos/king-faisal.jpg', art:'faisal', title:'King Faisal Building', cap:'Home of Al-Farouki Hall, renovated and turned over in January 2025.'},
  {file:'photos/campus-grounds.jpg', art:'grounds', title:'Campus grounds', cap:'Winding pathways, covered walks and open fields across the campus.'}
];

const HIGHLIGHTS = [
  ['Lake Lanao', 'The campus sits on high ground overlooking Lake Lanao, the country\'s second largest lake.'],
  ['Mount Ragang', 'Known as the "Sleeping Lady" because of its shape, it\'s best seen from the campus golf course.'],
  ['Aga Khan Museum', 'The university museum, a landmark of Lanao del Sur, alongside a Natural Science Museum.'],
  ['King Faisal Center', 'The King Faisal Center for Islamic, Arabic and Asian Studies, housed in the renovated King Faisal Building.'],
  ['18-hole golf course', 'A campus landmark where the community and visitors can picnic and enjoy the view.'],
  ['Covered walkways', 'It rains often in Marawi, so long covered pathways connect much of the campus.']
];

const TIMELINE = [
  ['1961', 'MSU is established in Marawi City on September 1 under Republic Act 1387, authored by the late Senator Domocao Alonto.'],
  ['1962', 'First classes open with 282 students and 12 faculty. The pioneering colleges are Liberal Arts, Education, and Community Development and Public Administration.'],
  ['1969', 'The College of Forestry is added.'],
  ['1974', 'The Science Training Center is founded on the Marawi campus.'],
  ['2001', 'Three CHED-supervised institutions (LNCAT, MSAT and LNAC) are integrated into the MSU System.'],
  ['2025', 'Renovated King Faisal Building and Islamic Banking and Finance Building are turned over on January 13.']
];

const COLLEGES = [
  'College of Agriculture', 'College of Business Administration and Accountancy', 'College of Education',
  'College of Engineering', 'College of Fisheries and Aquatic Sciences', 'College of Hospitality and Tourism Management',
  'College of Law', 'College of Natural Sciences and Mathematics', 'College of Social Sciences and Humanities',
  'College of Sports, Physical Education and Recreation', 'King Faisal Center for Islamic, Arabic and Asian Studies', 'Graduate Studies'
];
const ORG_COLLEGES = ['University-wide'].concat(COLLEGES);

const CAMPUSES = ['MSU-Main (Marawi)', 'MSU-Iligan Institute of Technology', 'MSU-General Santos', 'MSU-Naawan', 'MSU-Maguindanao',
  'MSU-Sulu', 'MSU-Tawi-Tawi College of Technology and Oceanography', 'MSU-Buug', 'MSU-Lanao National College of Arts and Trades',
  'MSU-Maigo School of Arts and Trades', 'MSU-Lanao del Norte Agricultural College'];

const CAT_COLOR = {Academic:'#7a1020', Cultural:'#b4531a', Sports:'#1d6f42', Religious:'#1f5f8b', Service:'#6b3fa0'};

function portalLogo(size) {
  return `<span class="logo" style="width:${size}px;height:${size}px"><svg viewBox="0 0 64 64" aria-hidden="true">
    <path d="M32 2 L59 11 V31 C59 47 47 57 32 62 C17 57 5 47 5 31 V11 Z" fill="#d4a017"/>
    <path d="M32 7 L54 14.5 V31 C54 44 44 52.5 32 56.5 C20 52.5 10 44 10 31 V14.5 Z" fill="#7a1020"/>
    <path d="M32 21 L20 33 M32 21 L44 33 M20 33 L44 33" stroke="#f4c542" stroke-width="2"/>
    <circle cx="32" cy="21" r="5" fill="#f4c542"/><circle cx="20" cy="33" r="4" fill="#f4c542"/><circle cx="44" cy="33" r="4" fill="#f4c542"/>
    <text x="32" y="49" text-anchor="middle" font-size="9.5" font-weight="700" fill="#fff" font-family="Segoe UI,Arial">IORG</text>
  </svg></span>`;
}

function orgLogo(o, size) {
  const c = CAT_COLOR[o.cat] || '#7a1020', ac = (o.ac || '?').slice(0, 5);
  const fs = ac.length <= 3 ? 20 : ac.length === 4 ? 16 : 13;
  return `<span class="logo" style="width:${size}px;height:${size}px"><svg viewBox="0 0 64 64" aria-hidden="true">
    <circle cx="32" cy="32" r="31" fill="#d4a017"/><circle cx="32" cy="32" r="27" fill="${c}"/>
    <circle cx="32" cy="32" r="23" fill="none" stroke="#f4c542" stroke-width="1" stroke-dasharray="2 3"/>
    <text x="32" y="${32 + fs * 0.35}" text-anchor="middle" font-size="${fs}" font-weight="700" fill="#fff" font-family="Segoe UI,Arial">${esc(ac)}</text>
  </svg>${o.logo ? `<img src="${esc(o.logo)}" alt="" onerror="this.remove()">` : ''}</span>`;
}

function art(kind) {
  const sky = '<rect width="400" height="300" fill="#f4d9a8"/><circle cx="330" cy="62" r="26" fill="#f4c542"/>';
  const mtn = '<path d="M0 175 Q60 120 120 150 Q170 105 230 140 Q300 110 400 150 V300 H0Z" fill="#8a6f8f"/>';
  const grass = '<rect y="230" width="400" height="70" fill="#6f9a45"/>';
  const win = (x0, y0, cols, rows) => { let s = ''; for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) s += `<rect x="${x0 + c * 34}" y="${y0 + r * 30}" width="20" height="18" fill="#7a1020" opacity=".75"/>`; return s; };
  const tree = x => `<rect x="${x - 3}" y="200" width="6" height="35" fill="#5b3a1a"/><circle cx="${x}" cy="195" r="20" fill="#3f6e2a"/>`;
  const scenes = {
    lake: sky + mtn + '<rect y="185" width="400" height="115" fill="#3f7ea6"/><path d="M30 215 H120 M200 240 H310 M80 268 H180 M260 285 H370" stroke="#a9cde3" stroke-width="3"/>',
    golf: sky + mtn + '<path d="M0 195 Q120 160 230 190 T400 185 V300 H0Z" fill="#6f9a45"/><path d="M0 245 Q150 215 400 245 V300 H0Z" fill="#557d33"/><line x1="250" y1="140" x2="250" y2="195" stroke="#4a2f14" stroke-width="3"/><path d="M250 140 L288 150 L250 160Z" fill="#7a1020"/>',
    library: sky + grass + '<rect x="70" y="110" width="260" height="125" fill="#efe6d6" stroke="#7a1020" stroke-width="3"/><rect x="70" y="100" width="260" height="14" fill="#7a1020"/>' + win(92, 128, 7, 2) + '<rect x="182" y="190" width="36" height="45" fill="#7a1020"/>',
    museum: sky + grass + '<rect x="95" y="125" width="210" height="110" fill="#efe6d6" stroke="#7a1020" stroke-width="3"/><path d="M80 128 L200 75 L320 128Z" fill="#7a1020"/>' + [115, 155, 235, 275].map(x => `<rect x="${x}" y="140" width="12" height="95" fill="#d9cdb6"/>`).join('') + '<rect x="183" y="185" width="34" height="50" fill="#7a1020"/>' + tree(50) + tree(355),
    faisal: sky + grass + '<rect x="60" y="120" width="280" height="115" fill="#efe6d6" stroke="#7a1020" stroke-width="3"/>' + [0,1,2,3,4,5,6].map(i => `<path d="M${78 + i * 38} 235 V175 Q${88 + i * 38} 155 ${98 + i * 38} 175 V235" fill="#d4a017" opacity=".55"/>`).join('') + '<rect x="60" y="110" width="280" height="12" fill="#7a1020"/>',
    grounds: sky + mtn + '<rect y="200" width="400" height="100" fill="#6f9a45"/><path d="M170 300 Q200 240 230 200 L245 200 Q225 245 230 300Z" fill="#e8dcc4"/>' + tree(60) + tree(110) + tree(300) + tree(350)
  };
  return `<svg viewBox="0 0 400 300" preserveAspectRatio="xMidYMid slice" aria-hidden="true">${scenes[kind] || scenes.grounds}</svg>`;
}

// ---------------------------------------------------------------------
// Data: loaded from Supabase into the same shape the prototype used.
// Row Level Security decides what each user gets back.
// ---------------------------------------------------------------------
let DB = emptyDB();
let loadedAt = 0;
let returnTo = null;

function emptyDB() {
  return {session: null, cats: [], catIds: {}, users: [], orgs: [], members: [], orgAdmins: [],
    apps: [], anns: [], events: [], notifs: [], counts: {}, photos: []};
}
const must = r => { if (r.error) throw r.error; return r.data; };
const lower = s => String(s || '').toLowerCase();

async function loadAll() {
  const { data: { session } } = await sb.auth.getSession();
  const get = p => p.then(must);
  const base = [
    get(sb.from('categories').select('category_id, category_name').order('category_id')),
    get(sb.from('organizations').select('*').order('organization_name')),
    get(sb.from('officers').select('*').order('display_order').order('officer_id')),
    get(sb.from('announcements').select('*').order('date_posted', {ascending: false})),
    get(sb.rpc('org_member_counts')),
    sb.from('campus_photos').select('*').order('date_added', {ascending: false})
      .then(r => r.error ? [] : r.data)              // [] until update_001 is run
  ];
  const signedIn = session ? [
    get(sb.from('users').select('*, roles(role_name)')),
    get(sb.from('org_admins').select('*')),
    get(sb.from('members').select('*')),
    get(sb.from('membership_applications').select('*')),
    get(sb.from('notifications').select('*').order('date_created', {ascending: false}))
  ] : [];
  const [cats, orgs, officers, posts, counts, photos, users = [], admins = [], members = [], apps = [], notifs = []] =
    await Promise.all(base.concat(signedIn));

  const db = emptyDB();
  const catName = {};
  cats.forEach(c => { catName[c.category_id] = c.category_name; db.catIds[c.category_name] = c.category_id; db.cats.push(c.category_name); });
  db.users = users.map(u => ({id: u.user_id, auth: u.auth_id, first: u.first_name, last: u.last_name,
    role: u.roles?.role_name === 'OSA Admin' ? 'admin' : 'student', sid: u.student_id || '', email: u.email,
    college: u.college || '', active: u.status === 'Active'}));
  db.orgs = orgs.map(o => ({id: o.organization_id, name: o.organization_name, ac: o.acronym || '',
    cat: catName[o.category_id], col: o.college, desc: o.description, founded: o.founded_year,
    adviser: o.adviser || '', meets: o.meeting_schedule || '', active: o.status === 'Active',
    sub: o.submission_status, logo: o.logo_path, mission: o.mission_vision || '',
    contact: o.contact_details || '', reqs: o.membership_requirements || '',
    officers: officers.filter(f => f.organization_id === o.organization_id)
      .map(f => ({id: f.officer_id, name: f.officer_name, pos: f.position, order: f.display_order}))}));
  db.orgAdmins = admins.map(x => ({u: x.user_id, o: x.organization_id, since: x.date_assigned}));
  db.members = members.map(m => ({id: m.member_id, u: m.user_id, o: m.organization_id, since: m.date_joined,
    status: lower(m.status), removed: m.date_removed}));
  db.apps = apps.map(a => ({id: a.application_id, u: a.student_user_id, o: a.organization_id, year: a.year_level,
    program: a.program, contact: a.contact_number, msg: a.reason_for_joining, s: lower(a.status),
    remark: a.remark || '', by: a.reviewed_by, reviewed: a.date_reviewed, date: a.date_submitted}));
  posts.forEach(p => {
    const base = {id: p.announcement_id, o: p.organization_id, by: p.posted_by, title: p.title, body: p.details || ''};
    if (p.post_type === 'Event') db.events.push(Object.assign(base, {date: p.event_date, place: p.venue, posted: p.date_posted}));
    else db.anns.push(Object.assign(base, {date: p.date_posted, edited: p.date_edited}));
  });
  db.notifs = notifs.map(n => ({id: n.notification_id, u: n.user_id, msg: n.message, link: n.link,
    read: n.is_read, date: n.date_created}));
  counts.forEach(c => { db.counts[c.organization_id] = Number(c.members); });
  db.photos = photos.map(p => ({id: p.photo_id, src: p.image_url, title: p.title, cap: p.caption || '', path: p.storage_path}));
  db.session = session ? (db.users.find(u => u.auth === session.user.id)?.id ?? null) : null;

  DB = db;
  loadedAt = Date.now();
}

const CONSTRAINT_MSG = {
  uq_org_name_lower: 'An organization with this name already exists.',
  uq_one_pending_per_org: 'You already have a pending application to this organization.',
  uq_one_active_membership: 'This student is already a member.',
  users_student_id_key: 'This student ID is already registered.',
  chk_event_fields: 'An event needs a date and a venue.',
  chk_announcement_details: 'An announcement needs details.'
};
function errText(e) {
  const m = (e && e.message) || String(e);
  for (const k in CONSTRAINT_MSG) if (m.includes(k)) return CONSTRAINT_MSG[k];
  if (/Failed to fetch|NetworkError|Load failed/i.test(m)) return 'Can\'t reach the server. Check your internet connection and try again.';
  if (e && e.code === '42501' || /row-level security|permission denied/i.test(m)) return 'You\'re not allowed to do that.';
  return m;
}

// Run a change, reload the data, then show the result.
// work() may return false when it has already shown its own message.
async function act(work, okMsg, then) {
  try {
    if (await work() === false) return;
    await loadAll();
    if (okMsg) flash(okMsg);
    if (then) then(); else render();
  } catch (e) {
    console.error(e);
    flash(errText(e), true);
  }
}
async function refuse(msg) { await loadAll(); flash(msg, true); render(); return false; }

// ---------------------------------------------------------------------
// State and helpers
// ---------------------------------------------------------------------
let page = 'home', param = null;
let q = '', cf = '', cc = '';          // organization search and filters
let uq = '', ur = '', us = '';         // user search and filters (UC14)
let mq = '';                           // member search (UC12)
let af = '';                           // application status filter (UC11)
let editPost = null, editOrg = null, editPhoto = null;   // edit modes

const $ = id => document.getElementById(id);
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const nl = s => esc(s).replace(/\n/g, '<br>');
const me = () => DB.users.find(u => u.id === DB.session) || null;
const user = id => DB.users.find(x => x.id === id);
const uname = id => { const u = user(id); return u ? u.first + ' ' + u.last : 'Unknown'; };
const org = id => DB.orgs.find(o => o.id === id);
const nowIso = () => new Date().toISOString();
const activeMember = (u, o) => DB.members.find(m => m.u === u && m.o === o && m.status === 'active');
const isMember = (u, o) => !!activeMember(u, o);
const isOrgAdminOf = (u, o) => DB.orgAdmins.some(x => x.u === u && x.o === o);
const canManage = o => { const u = me(); return !!u && u.active && isOrgAdminOf(u.id, o); };      // BR-04
const managed = () => { const u = me(); return u ? DB.orgs.filter(o => isOrgAdminOf(u.id, o.id)) : []; };
const isOsa = () => me()?.role === 'admin';
const roleLabel = u => u.role === 'admin' ? 'OSA Admin' : (DB.orgAdmins.some(x => x.u === u.id) ? 'Org Admin' : 'Student');
const memberCount = o => DB.counts[o] || 0;
const pendingFor = o => DB.apps.filter(a => a.o === o && a.s === 'pending').length;
const canEditPost = p => p.o ? canManage(p.o) : isOsa();
const canEditOrg = o => canManage(o) || isOsa();
// Names of other users are only visible to admins, so fall back to the organization
const posterName = a => user(a.by) ? uname(a.by) : (a.o ? org(a.o)?.name || 'Unknown' : 'Office of Student Affairs');
const fmt = d => new Date(d).toLocaleString('en-PH', {month:'short', day:'numeric', year:'numeric', hour:'numeric', minute:'2-digit'});
const fmtDate = d => new Date(d).toLocaleDateString('en-PH', {month:'short', day:'numeric', year:'numeric'});
const toLocalInput = iso => { const d = new Date(iso); return new Date(d - d.getTimezoneOffset() * 6e4).toISOString().slice(0, 16); };
const subBadge = o => !o.active ? '<span class="tag inactive">Inactive</span>'
  : o.sub === 'Open' ? '<span class="tag open">Accepting applications</span>' : '<span class="tag closed">Not accepting applications</span>';
const fe = id => `<div class="err" id="e_${id}"></div>`;
const req = '<span class="req">*</span>';
function clearErr() { document.querySelectorAll('.err').forEach(e => e.textContent = ''); }
function setErr(id, m) { const e = $('e_' + id); if (e) e.textContent = m; return false; }
function flash(m, bad) { $('flash').innerHTML = '<div class="flash' + (bad ? ' bad' : '') + '">' + esc(m) + '</div>'; clearTimeout(flash.t); flash.t = setTimeout(() => $('flash').innerHTML = '', 4000); }
async function go(p, x) {
  page = p; param = x ?? null; editPost = null; editOrg = null; editPhoto = null;
  if (Date.now() - loadedAt > 30000) {            // refresh data that may be stale
    try { await loadAll(); } catch (e) { showLoadError(e); return; }
  }
  render(); window.scrollTo(0, 0);
}
function loginTo(p, x) { returnTo = {p, x: x ?? null}; go('login'); }
function lb(el) { const i = el.querySelector('img'); if (!i) return; $('lbimg').src = i.src; $('lbcap').textContent = el.dataset.t || ''; $('lb').classList.add('on'); }
function resizeImage(file, max, cb) {
  const r = new FileReader();
  r.onload = () => {
    const img = new Image();
    img.onload = () => {
      const s = Math.min(1, max / Math.max(img.width, img.height));
      const c = document.createElement('canvas');
      c.width = Math.round(img.width * s); c.height = Math.round(img.height * s);
      c.getContext('2d').drawImage(img, 0, 0, c.width, c.height);
      cb(c.toDataURL(file.type === 'image/png' ? 'image/png' : 'image/jpeg', 0.8));
    };
    img.src = r.result;
  };
  r.readAsDataURL(file);
}

// ---------------------------------------------------------------------
// Shared pieces
// ---------------------------------------------------------------------
function upcoming(filter, limit) {
  const now = Date.now();
  const list = DB.events.filter(e => new Date(e.date).getTime() >= now - 36e5 && filter(e)).sort((a, b) => new Date(a.date) - new Date(b.date));
  return limit ? list.slice(0, limit) : list;
}
function eventList(list, controls) {
  if (!list.length) return '<p class="mut">No upcoming events.</p>';
  return list.map(e => { const d = new Date(e.date), o = e.o ? org(e.o) : null;
    return `<div class="ev"><div class="day"><span>${d.toLocaleDateString('en-PH', {month:'short'})}</span><b>${d.getDate()}</b></div>
      <div style="flex:1"><b>${esc(e.title)}</b><div class="mut">${d.toLocaleDateString('en-PH', {weekday:'long'})}, ${d.toLocaleTimeString('en-PH', {hour:'numeric', minute:'2-digit'})} · ${esc(e.place)}</div>
      ${e.body ? `<div class="mut">${nl(e.body)}</div>` : ''}
      <div class="col">${o ? esc(o.name) : 'Campus-wide'}</div>
      ${controls && canEditPost(e) ? `<div style="margin-top:4px"><button class="btn sm ghost" onclick="startEdit('ev',${e.id})">Edit</button> <button class="btn sm no" onclick="delPost('ev',${e.id})">Delete</button></div>` : ''}
      </div></div>`; }).join('');
}

function nav() {
  const u = me();
  $('brand').innerHTML = portalLogo(40) + '<div>MSU <span>iOrg</span><small>Main Campus · Marawi City</small></div>';
  let items = [['home','Home'], ['about','About MSU-Main'], ['campus','Campus'], ['orgs','Organizations'], ['anns','Announcements']];
  if (!u) items.push(['login','Log in'], ['register','Register']);
  else {
    const unread = DB.notifs.filter(n => n.u === u.id && !n.read).length;
    const pend = managed().reduce((s, o) => s + pendingFor(o.id), 0);
    items.push(['dash','Dashboard']);
    if (u.role === 'student') items.push(['myapps','My applications']);
    if (managed().length) items.push(['apps', 'Applications' + (pend ? '<span class="cnt">' + pend + '</span>' : '')]);
    if (u.role === 'admin') items.push(['admin','Manage orgs'], ['users','User accounts']);
    items.push(['notifs', 'Notifications' + (unread ? '<span class="cnt">' + unread + '</span>' : '')]);
    items.push(['logout', 'Log out (' + esc(u.first) + ')']);
  }
  $('links').innerHTML = items.map(([k, l]) => `<button class="${page === k ? 'on' : ''}" onclick="${k === 'logout' ? 'logout()' : `go('${k}')`}">${l}</button>`).join('');
}

function annCard(a, controls) {
  const o = a.o ? org(a.o) : null;
  return `<div class="card"><div class="ohead">${o ? orgLogo(o, 36) : portalLogo(36)}<div><span class="tag ${o ? '' : 'gold'}">${o ? esc(o.name) : 'Campus-wide'}</span></div></div>
    <h3 style="margin:10px 0 4px">${esc(a.title)}</h3><p style="margin:0 0 8px">${nl(a.body)}</p>
    <span class="mut">Posted by ${esc(posterName(a))} · ${fmt(a.date)}${a.edited ? ' · edited' : ''}</span>
    ${controls && canEditPost(a) ? `<div style="margin-top:8px"><button class="btn sm ghost" onclick="startEdit('ann',${a.id})">Edit</button> <button class="btn sm no" onclick="delPost('ann',${a.id})">Delete</button></div>` : ''}</div>`;
}

function linkButtons() {
  return `<div style="display:grid;gap:8px">
    <a class="btn" href="${LINKS.site}" target="_blank" rel="noopener">Official website</a>
    <a class="btn ghost" href="${LINKS.about}" target="_blank" rel="noopener">About MSU</a>
    <a class="btn ghost" href="${LINKS.overview}" target="_blank" rel="noopener">University overview</a>
    <a class="btn ghost" href="${LINKS.mandate}" target="_blank" rel="noopener">University mandate</a>
    <a class="btn ghost" href="${LINKS.system}" target="_blank" rel="noopener">MSU System campuses</a>
    <a class="btn ghost" href="${LINKS.admissions}" target="_blank" rel="noopener">Office of Admissions</a>
    <a class="btn ghost" href="${LINKS.museum}" target="_blank" rel="noopener">Aga Khan Museum</a>
  </div>`;
}

function photoForm() {                                      // OSA: add or edit a campus photo
  const p = editPhoto ? DB.photos.find(x => x.id === editPhoto) : null;
  return `<div class="card" id="photoform" style="margin-top:16px"><h3 style="margin-top:0">${p ? 'Edit photo' : 'Add a photo'}</h3>
    <label>${p ? 'Replace the picture (optional)' : 'Picture ' + req}</label><input type="file" id="pf" accept="image/png,image/jpeg,image/webp">
    <div class="mut">PNG, JPG or WEBP, at most 5 MB.</div>${fe('pf')}
    <label>Title ${req}</label><input id="pt" maxlength="150" value="${esc(p?.title)}" placeholder="Students at the Main Library">${fe('pt')}
    <label>Caption</label><input id="pc2" maxlength="300" value="${esc(p?.cap)}" placeholder="A short description">
    <button class="btn" id="pbtn" style="margin-top:10px" onclick="savePhoto()">${p ? 'Save changes' : 'Upload'}</button>
    ${p ? `<button class="btn ghost" style="margin-top:10px" onclick="editPhoto=null;render()">Cancel</button>` : ''}</div>`;
}

function photoGrid(limit) {
  const admin = isOsa();
  const added = DB.photos.map(p => `<div><div class="ph" data-t="${esc(p.title)}" onclick="lb(this)">
      <img src="${esc(p.src)}" alt="${esc(p.title)}"></div>
      <div class="cap">${esc(p.title)}</div><div class="mut">${esc(p.cap)}</div>
      ${admin ? `<div style="margin-top:6px"><button class="btn sm ghost" onclick="editPhoto=${p.id};render();$('photoform')?.scrollIntoView({behavior:'smooth'})">Edit</button> <button class="btn sm no" onclick="delPhoto(${p.id})">Delete</button></div>` : ''}</div>`);
  const preset = PHOTOS.map(p => `<div><div class="ph" data-t="${esc(p.title)}" onclick="lb(this)">
      ${art(p.art)}
      <img src="${p.file}" alt="${esc(p.title)}" onerror="this.parentNode.classList.add('missing');this.remove()">
      <span class="hint">Illustration · add ${p.file}</span></div>
      <div class="cap">${esc(p.title)}</div><div class="mut">${esc(p.cap)}</div></div>`);
  const all = added.concat(preset);
  return `<div class="grid3">${(limit ? all.slice(0, limit) : all).join('')}</div>`;
}

function orgCard(o) {
  return `<div class="card" style="cursor:pointer;margin:0" onclick="go('org',${o.id})">
    <div class="ohead">${orgLogo(o, 52)}<div><span class="tag">${esc(o.cat)}</span><h3 style="margin:4px 0 0;font-size:16px">${esc(o.name)}</h3><div class="col">${esc(o.col)}</div></div></div>
    <p class="mut">${esc(o.desc)}</p><span class="mut">${memberCount(o.id)} members${o.founded ? ' · since ' + o.founded : ''}</span><div style="margin-top:6px">${subBadge(o)}</div></div>`;
}

function appDetails(a) {
  const st = user(a.u) || {};
  return `<div class="detail">
    <div><span>Student ID</span><br>${esc(st.sid)}</div><div><span>College</span><br>${esc(st.college)}</div>
    <div><span>Email</span><br>${esc(st.email)}</div><div><span>Year level</span><br>${esc(a.year)}</div>
    <div><span>Program</span><br>${esc(a.program)}</div><div><span>Contact number</span><br>${esc(a.contact)}</div></div>
    <div class="mut"><b>Reason for joining:</b> ${nl(a.msg)}</div>`;
}

// ---------------------------------------------------------------------
// Views
// ---------------------------------------------------------------------
const PAGE_LINK = /^[a-z]+$/;
const V = {
  home() {
    const u = me();
    const active = DB.orgs.filter(o => o.active);
    const colCount = new Set(active.filter(o => o.col !== 'University-wide').map(o => o.col)).size;
    const featured = active.slice().sort((a, b) => memberCount(b.id) - memberCount(a.id)).slice(0, 3);
    return `<div class="hero">${portalLogo(110)}<div style="flex:1;min-width:260px">
      <span class="tag gold">Mindanao State University · Main Campus</span>
      <h1>One home for every student organization at MSU-Main</h1>
      <p>Discover recognized organizations, apply for membership online, and track your applications, all in one place.</p>
      ${u ? `<button class="btn goldb" onclick="go('dash')">Go to your dashboard</button>` : `<button class="btn goldb" onclick="go('register')">Get started</button> <button class="btn ghost" onclick="go('login')">Log in</button>`}
      <button class="btn ghost" onclick="go('orgs')">Browse organizations</button></div>
    </div>
    <div class="grid" style="margin-bottom:14px">
      <div class="stat"><b>${active.length}</b><span class="mut">Recognized organizations</span></div>
      <div class="stat"><b>${active.filter(o => o.sub === 'Open').length}</b><span class="mut">Accepting applications</span></div>
      <div class="stat"><b>${colCount}</b><span class="mut">Colleges represented</span></div>
      <div class="stat"><b>${upcoming(() => true).length}</b><span class="mut">Upcoming events</span></div>
    </div>
    <div class="two">
      <div>
        <h2 style="margin-top:0">Featured organizations</h2>
        <div class="grid">${featured.map(orgCard).join('')}</div>
        <p><button class="btn ghost" onclick="go('orgs')">See all ${active.length} organizations</button></p>
        <h2>Around the campus</h2>${photoGrid(3)}
        <p><button class="btn ghost" onclick="go('campus')">See all campus photos</button></p>
      </div>
      <div>
        <div class="card"><h3 style="margin-top:0">Upcoming events</h3>${eventList(upcoming(() => true, 5))}</div>
        <div class="card"><h3 style="margin-top:0">Latest news</h3>${DB.anns.slice(0, 3).map(a => `<div class="row" style="display:block"><b>${esc(a.title)}</b><div class="mut">${a.o ? esc(org(a.o)?.name) + ' · ' : ''}${fmt(a.date)}</div></div>`).join('') || '<p class="mut">No announcements yet.</p>'}
          <button class="btn sm ghost" onclick="go('anns')">All announcements</button></div>
        <div class="card"><h3 style="margin-top:0">MSU-Main links</h3><p class="mut">These open the official msumain.edu.ph website in a new tab.</p>${linkButtons()}</div>
      </div>
    </div>`;
  },

  about() {
    return `<div class="hero"><div><span class="tag gold">Est. September 1, 1961</span><h1>Mindanao State University – Main Campus</h1>
      <p>The flagship campus of the MSU System, in Marawi City, Lanao del Sur, overlooking Lake Lanao.</p>
      <a class="btn goldb" href="${LINKS.site}" target="_blank" rel="noopener">Visit the official website</a>
      <button class="btn ghost" onclick="go('campus')">View campus photos</button></div></div>
    <div class="two"><div>
      <div class="card"><h2 style="margin-top:0">History</h2>
        <p>Mindanao State University was established in Marawi City on September 1, 1961 through its charter, Republic Act 1387. Its principal author was the late Senator Domocao Alonto.</p>
        <p>The main campus opened its first classes in 1962 with 282 students and 12 faculty members. Since then, MSU has grown into a multi-campus, supra-regional university system serving over 69,000 students with nearly 3,100 faculty.</p>
        <p>MSU describes itself as the second largest state university in the country, next to the University of the Philippines.</p>
      </div>
      <div class="card"><h2 style="margin-top:0">Timeline</h2><div class="tl">${TIMELINE.map(([y, t]) => `<div><b>${y}</b><br>${esc(t)}</div>`).join('')}</div></div>
      <div class="card"><h2 style="margin-top:0">Selected colleges and units</h2><p class="mut">MSU-Main has 16 colleges. Click one to see its organizations.</p>
        <div class="grid">${COLLEGES.map((c, i) => `<div class="row" style="border:0;padding:4px 0"><a href="#" onclick="cc=COLLEGES[${i}];go('orgs');return false">• ${esc(c)}</a></div>`).join('')}</div></div>
    </div><div>
      <div class="card"><h3 style="margin-top:0">Quick facts</h3>
        <div class="row"><span class="mut">Location</span><b>Marawi City, Lanao del Sur</b></div>
        <div class="row"><span class="mut">Established</span><b>September 1, 1961</b></div>
        <div class="row"><span class="mut">Charter</span><b>Republic Act 1387</b></div>
        <div class="row"><span class="mut">Campus area</span><b>About 1,000 hectares</b></div>
        <div class="row"><span class="mut">Colleges</span><b>16</b></div>
        <div class="row"><span class="mut">Colors</span><b>Maroon and Gold</b></div>
        <div class="row"><span class="mut">Mascot</span><b>Sarimanok</b></div>
      </div>
      <div class="card"><h3 style="margin-top:0">The MSU System</h3><p class="mut">The Marawi campus is the main campus of the system.</p>
        ${CAMPUSES.map(c => `<div class="row">${esc(c)}</div>`).join('')}</div>
      <div class="card"><h3 style="margin-top:0">Official links</h3>${linkButtons()}</div>
    </div></div>`;
  },

  campus() {
    return `<h2>Campus and photos</h2>
    <div class="grid" style="margin-bottom:16px">${HIGHLIGHTS.map(([t, d]) => `<div class="card" style="margin:0"><span class="tag gold">Highlight</span><h3 style="margin:8px 0 4px">${esc(t)}</h3><p class="mut" style="margin:0">${esc(d)}</p></div>`).join('')}</div>
    <h2>Photo gallery</h2><p class="mut">Click a photo to enlarge it.</p>
    ${photoGrid()}
    ${isOsa() ? photoForm() : ''}`;
  },

  // UC02 Login
  login() {
    return `<div class="card auth"><div style="text-align:center">${portalLogo(72)}</div><h2 style="margin-top:8px;text-align:center">Log in to MSU iOrg</h2>
      <label>Email ${req}</label><input id="le" type="email" placeholder="name@msu.edu">${fe('le')}
      <label>Password ${req}</label><input id="lp" type="password" onkeydown="if(event.key==='Enter')login()">${fe('lp')}
      <div class="err" id="err"></div>
      <button class="btn" style="width:100%" id="lbtn" onclick="login()">Log in</button>
      <p class="mut">No account yet? <a href="#" onclick="go('register');return false">Register here</a></p></div>`;
  },

  // UC01 Register Account
  register() {
    return `<div class="card auth"><div style="text-align:center">${portalLogo(72)}</div><h2 style="margin-top:8px;text-align:center">Create a student account</h2>
      <div class="half"><div><label>First name ${req}</label><input id="rf" maxlength="75">${fe('rf')}</div>
      <div><label>Last name ${req}</label><input id="rl" maxlength="75">${fe('rl')}</div></div>
      <label>Student ID ${req}</label><input id="rs" placeholder="2024-0001" maxlength="9">${fe('rs')}
      <label>College ${req}</label><select id="rc"><option value="">Select your college</option>${COLLEGES.map(c => `<option>${esc(c)}</option>`).join('')}</select>${fe('rc')}
      <label>Email ${req}</label><input id="re" type="email" placeholder="name@msu.edu" maxlength="150">${fe('re')}
      <label>Password ${req}</label><input id="rp" type="password" placeholder="At least 8 characters">${fe('rp')}
      <label>Confirm password ${req}</label><input id="rp2" type="password">${fe('rp2')}
      <label style="font-weight:400;display:flex;align-items:flex-start;margin-top:12px"><input type="checkbox" id="rcons">
        <span>I agree that MSU iOrg may collect and use my name, student ID, college and email to manage my account and membership applications, in line with the Data Privacy Act of 2012 (RA 10173).</span></label>${fe('rcons')}
      <button class="btn" style="width:100%;margin-top:8px" id="rbtn" onclick="register()">Register</button>
      <p class="mut">Already have an account? <a href="#" onclick="go('login');return false">Log in</a></p></div>`;
  },

  dash() {
    const u = me();
    let h = `<h2>Welcome, ${esc(u.first)} <span class="tag">${roleLabel(u)}</span></h2>`;
    if (u.role === 'admin') {
      h += `<div class="grid" style="margin-bottom:14px">${[['Active users', DB.users.filter(x => x.active).length], ['Active organizations', DB.orgs.filter(o => o.active).length],
        ['Active memberships', Object.values(DB.counts).reduce((s, n) => s + n, 0)], ['Pending applications', DB.apps.filter(a => a.s === 'pending').length]]
        .map(([k, v]) => `<div class="stat"><b>${v}</b><span class="mut">${k}</span></div>`).join('')}</div>
        <div class="card"><h3 style="margin-top:0">OSA tools</h3><button class="btn" onclick="go('admin')">Manage organizations</button> <button class="btn ghost" onclick="go('users')">Manage user accounts</button> <button class="btn ghost" onclick="go('anns')">Post a campus-wide announcement</button></div>`;
    }
    const mg = managed();
    if (mg.length) {
      h += `<div class="card"><h3 style="margin-top:0">Organizations you manage</h3>${mg.map(o => `<div class="row"><span class="ohead">${orgLogo(o, 32)}<span><a href="#" onclick="go('org',${o.id});return false">${esc(o.name)}</a><br>${subBadge(o)}</span></span>
        <span class="mut">${memberCount(o.id)} members · ${pendingFor(o.id)} pending</span>
        <span><button class="btn sm" onclick="go('apps',${o.id})">Applications</button> <button class="btn sm ghost" onclick="go('members',${o.id})">Members</button> <button class="btn sm ghost" onclick="go('orgedit',${o.id})">Edit profile</button>
        <button class="btn sm ${o.sub === 'Open' ? 'no' : 'ok'}" onclick="toggleSub(${o.id})">${o.sub === 'Open' ? 'Close applications' : 'Open applications'}</button></span></div>`).join('')}</div>`;
    }
    if (u.role === 'admin') {
      return h + `<div class="two"><div><h3>Latest announcements</h3>${DB.anns.slice(0, 5).map(a => annCard(a)).join('') || '<p class="mut">No announcements yet.</p>'}</div>
        <div><div class="card"><h3 style="margin-top:0">Upcoming events</h3>${eventList(upcoming(() => true, 5))}</div></div></div>`;
    }
    const mine = DB.members.filter(m => m.u === u.id && m.status === 'active');
    const apps = DB.apps.filter(a => a.u === u.id).sort((a, b) => new Date(b.date) - new Date(a.date));
    const news = DB.anns.filter(a => !a.o || isMember(u.id, a.o) || canManage(a.o)).slice(0, 5);
    const evs = upcoming(e => !e.o || isMember(u.id, e.o) || canManage(e.o), 5);
    h += `<div class="two"><div><h3>Latest announcements</h3>${news.map(a => annCard(a)).join('') || '<p class="mut">No announcements yet.</p>'}</div><div>
      <div class="card"><h3 style="margin-top:0">Your upcoming events</h3>${eventList(evs)}</div>
      <div class="card"><h3 style="margin-top:0">Your organizations</h3>${mine.map(m => `<div class="row"><span class="ohead">${orgLogo(org(m.o), 30)}<a href="#" onclick="go('org',${m.o});return false">${esc(org(m.o)?.name)}</a></span>
        ${isOrgAdminOf(u.id, m.o) ? '<span class="tag gold">Org Admin</span>' : `<button class="btn sm ghost" onclick="leaveOrg(${m.id})">Leave</button>`}</div>`).join('') || '<p class="mut">You haven\'t joined any organization yet. <a href="#" onclick="go(\'orgs\');return false">Browse organizations</a></p>'}</div>
      <div class="card"><h3 style="margin-top:0">Your applications</h3>${apps.slice(0, 5).map(a => `<div class="row"><span>${esc(org(a.o)?.name)}</span><span class="${a.s}">${a.s}</span></div>`).join('') || '<p class="mut">No applications yet.</p>'}
        ${apps.length ? `<button class="btn sm ghost" onclick="go('myapps')">View all applications</button>` : ''}</div>
    </div></div>`;
    return h;
  },

  // UC03, UC04 Browse / search / filter
  orgs() {
    const list = DB.orgs.filter(o => o.active && (!cf || o.cat === cf) && (!cc || o.col === cc) && o.name.toLowerCase().includes(q.trim().toLowerCase()));
    return `<h2>Organizations</h2>
      <div class="filters"><input id="q" placeholder="Search by organization name" value="${esc(q)}" maxlength="100" style="flex:1;min-width:200px">
      <select id="cc" style="width:260px"><option value="">All colleges</option>${ORG_COLLEGES.map(c => `<option ${cc === c ? 'selected' : ''}>${esc(c)}</option>`).join('')}</select>
      <select id="cf" style="width:170px"><option value="">All categories</option>${DB.cats.map(c => `<option ${cf === c ? 'selected' : ''}>${c}</option>`).join('')}</select>
      ${q || cf || cc ? `<button class="btn sm ghost" onclick="q='';cf='';cc='';render()">Clear filters</button>` : ''}</div>
      <p class="mut">${list.length} organization${list.length === 1 ? '' : 's'} found</p>
      <div class="grid">${list.map(orgCard).join('') || '<div class="card"><b>No organizations found.</b><p class="mut">Try a different name, college or category.</p></div>'}</div>`;
  },

  // UC05 View Organization Profile
  org() {
    const o = org(param), u = me();
    if (!o || (!o.active && !canManage(o.id) && !isOsa())) return `<div class="card"><h2 style="margin-top:0">Organization not found</h2><p class="mut">This organization doesn't exist or is no longer active.</p><button class="btn" onclick="go('orgs')">Back to organizations</button></div>`;
    const pend = u && DB.apps.find(a => a.u === u.id && a.o === o.id && a.s === 'pending');
    let act;
    if (!o.active) act = `<p class="mut">This organization is inactive and is not accepting applications.</p>`;
    else if (!u) act = o.sub === 'Open' ? `<button class="btn" onclick="loginTo('apply',${o.id})">Log in to apply</button>` : `<button class="btn" disabled>Apply</button><p class="mut">Not accepting applications right now.</p>`;
    else if (u.role === 'admin') act = `<p class="mut">OSA Admin accounts can't apply for membership.</p>`;
    else if (isMember(u.id, o.id)) act = `<p class="approved">✔ You're a member</p>`;
    else if (pend) act = `<p class="pending">Your application is pending review.</p><button class="btn sm ghost" onclick="withdraw(${pend.id})">Withdraw application</button>`;
    else if (o.sub === 'Closed') act = `<button class="btn" disabled>Apply</button><p class="mut">Not accepting applications right now.</p>`;
    else act = `<button class="btn" onclick="go('apply',${o.id})">Apply for membership</button>`;
    const mgr = canManage(o.id), osaEdit = !mgr && isOsa();
    return `<button class="btn sm ghost" onclick="go('orgs')">← Back to organizations</button>
      <div class="card" style="margin-top:10px"><div class="ohead">${orgLogo(o, 84)}<div>
      <span class="tag">${esc(o.cat)}</span> <span class="tag gold">${esc(o.col)}</span> ${subBadge(o)}
      <h2 style="margin:6px 0 0">${esc(o.name)} <span class="mut">(${esc(o.ac)})</span></h2></div></div>
      <p>${nl(o.desc)}</p>
      ${o.mission ? `<h4 style="margin:10px 0 4px">Mission and vision</h4><p style="margin-top:0">${nl(o.mission)}</p>` : ''}
      <div class="grid" style="gap:6px">
        <div><span class="mut">Members</span><br><b>${memberCount(o.id)}</b></div>
        ${o.founded ? `<div><span class="mut">Founded</span><br><b>${o.founded}</b></div>` : ''}
        ${o.adviser ? `<div><span class="mut">Adviser</span><br><b>${esc(o.adviser)}</b></div>` : ''}
        ${o.meets ? `<div><span class="mut">Regular meetings</span><br><b>${esc(o.meets)}</b></div>` : ''}
        ${o.contact ? `<div><span class="mut">Contact</span><br><b>${esc(o.contact)}</b></div>` : ''}
      </div>
      ${mgr ? `<p style="margin-bottom:0"><button class="btn" onclick="go('orgedit',${o.id})">Edit profile</button> <button class="btn ghost" onclick="go('apps',${o.id})">Review applications (${pendingFor(o.id)})</button> <button class="btn ghost" onclick="go('members',${o.id})">Manage members</button> <button class="btn ghost" onclick="go('anns')">Post announcement or event</button>
        <button class="btn ${o.sub === 'Open' ? 'no' : 'ok'}" onclick="toggleSub(${o.id})">${o.sub === 'Open' ? 'Close applications' : 'Open applications'}</button></p>`
        : osaEdit ? `<p style="margin-bottom:0"><button class="btn" onclick="go('orgedit',${o.id})">Edit profile and logo</button></p>` : ''}</div>
      <div class="two"><div>
        <h3>Announcements</h3>${DB.anns.filter(a => a.o === o.id).map(a => annCard(a, true)).join('') || '<p class="mut">No announcements yet.</p>'}
      </div><div>
        <div class="card"><h3 style="margin-top:0">Membership</h3>
          ${o.reqs ? `<b style="font-size:14px">Requirements</b><ul style="margin:6px 0 12px;padding-left:20px;font-size:14px">${o.reqs.split('\n').filter(Boolean).map(r => `<li>${esc(r)}</li>`).join('')}</ul>` : ''}
          ${act}</div>
        <div class="card"><h3 style="margin-top:0">Upcoming events</h3>${eventList(upcoming(e => e.o === o.id), true)}</div>
        <div class="card"><h3 style="margin-top:0">Officers</h3>${o.officers.map(f => `<div class="row"><b>${esc(f.pos)}</b><span>${esc(f.name)}</span></div>`).join('') || '<p class="mut">No officers listed yet.</p>'}</div>
      </div></div>`;
  },

  // UC07 Submit Membership Application
  apply() {
    const o = org(param), u = me();
    const block = applyBlock(u, o);
    if (block) return `<div class="card auth"><h2 style="margin-top:0">Can't apply</h2><p>${esc(block)}</p><button class="btn" onclick="go('org',${o ? o.id : 0})">Back to organization</button></div>`;
    return `<button class="btn sm ghost" onclick="go('org',${o.id})">← Back to ${esc(o.name)}</button>
      <div class="card auth" style="max-width:620px;margin-top:10px"><div class="ohead">${orgLogo(o, 48)}<div><h2 style="margin:0">Membership application</h2><span class="mut">${esc(o.name)}</span></div></div>
      ${o.reqs ? `<div class="remark" style="margin-top:12px"><b>Requirements:</b> ${esc(o.reqs.split('\n').filter(Boolean).join(' · '))}</div>` : ''}
      <p class="mut" style="margin-bottom:0">These details come from your account:</p>
      <div class="half"><div><label>Full name</label><input readonly value="${esc(u.first + ' ' + u.last)}"></div>
      <div><label>Student ID</label><input readonly value="${esc(u.sid)}"></div>
      <div><label>College</label><input readonly value="${esc(u.college)}"></div>
      <div><label>Email</label><input readonly value="${esc(u.email)}"></div></div>
      <div class="half"><div><label>Year level ${req}</label><select id="ay"><option value="">Select</option>${YEAR_LEVELS.map(y => `<option>${y}</option>`).join('')}</select>${fe('ay')}</div>
      <div><label>Program ${req}</label><input id="ap" placeholder="BS Information Technology" maxlength="100">${fe('ap')}</div></div>
      <label>Contact number ${req}</label><input id="an" placeholder="09171234567" maxlength="13">${fe('an')}
      <label>Reason for joining ${req}</label><textarea id="ar" rows="4" maxlength="1000" placeholder="Tell the officers why you want to join"></textarea>${fe('ar')}
      <button class="btn" onclick="submitApp(${o.id})">Submit application</button> <button class="btn ghost" onclick="go('org',${o.id})">Cancel</button></div>`;
  },

  // UC08 Track Application Status
  myapps() {
    const u = me();
    const list = DB.apps.filter(a => a.u === u.id).sort((a, b) => new Date(b.date) - new Date(a.date));
    return `<h2>My applications</h2><div class="card">${list.map(a => { const o = org(a.o);
      return `<div class="row" style="display:block"><div style="display:flex;justify-content:space-between;gap:10px;flex-wrap:wrap">
        <span class="ohead">${orgLogo(o, 34)}<span><a href="#" onclick="go('org',${a.o});return false"><b>${esc(o?.name)}</b></a><br><span class="mut">Submitted ${fmt(a.date)}</span></span></span>
        <span><span class="${a.s}">${a.s[0].toUpperCase() + a.s.slice(1)}</span>${a.s === 'pending' ? ` <button class="btn sm ghost" onclick="withdraw(${a.id})">Withdraw</button>` : ''}</span></div>
        ${a.reviewed ? `<div class="mut" style="margin-top:4px">Reviewed ${fmtDate(a.reviewed)}</div>` : ''}
        ${a.remark ? `<div class="remark"><b>Remark from the officers:</b> ${esc(a.remark)}</div>` : ''}</div>`; }).join('')
      || `<p class="mut">You haven't applied to any organization yet.</p><button class="btn" onclick="go('orgs')">Browse organizations</button>`}</div>`;
  },

  // UC11 Review Membership Applications
  apps() {
    const mg = managed();
    const ids = param ? [param] : mg.map(o => o.id);
    const order = {pending:0, approved:1, rejected:1, withdrawn:2};
    const list = DB.apps.filter(a => ids.includes(a.o) && (!af || a.s === af))
      .sort((a, b) => (order[a.s] - order[b.s]) || (new Date(b.date) - new Date(a.date)));
    return `<h2>Membership applications${param ? ' · ' + esc(org(param)?.name) : ''}</h2>
      <div class="filters" style="margin-bottom:12px">
        ${mg.length > 1 ? `<select style="width:280px" onchange="go('apps', this.value ? +this.value : null)"><option value="">All my organizations</option>${mg.map(o => `<option value="${o.id}" ${param === o.id ? 'selected' : ''}>${esc(o.name)}</option>`).join('')}</select>` : ''}
        <select id="af" style="width:180px"><option value="">All statuses</option>${['pending','approved','rejected','withdrawn'].map(s => `<option value="${s}" ${af === s ? 'selected' : ''}>${s[0].toUpperCase() + s.slice(1)}</option>`).join('')}</select></div>
      <div class="card">${list.map(a => `<div class="row" style="display:block">
        <div style="display:flex;justify-content:space-between;gap:10px;flex-wrap:wrap"><span><b>${esc(uname(a.u))}</b> <span class="mut">→ ${esc(org(a.o)?.name)} · ${fmt(a.date)}</span></span><span class="${a.s}">${a.s[0].toUpperCase() + a.s.slice(1)}</span></div>
        ${appDetails(a)}
        ${a.s === 'pending' ? `<label>Remark (optional, the student will see this)</label><input id="rm_${a.id}" maxlength="500" placeholder="e.g. Welcome! Orientation is on Friday.">
          <div style="margin-top:6px"><button class="btn sm ok" onclick="decide(${a.id},true)">Approve</button> <button class="btn sm no" onclick="decide(${a.id},false)">Reject</button></div>`
        : a.reviewed ? `<div class="mut" style="margin-top:6px">${a.s === 'withdrawn' ? 'Withdrawn by the student' : 'Decided by ' + esc(uname(a.by))} · ${fmtDate(a.reviewed)}</div>${a.remark ? `<div class="remark">${esc(a.remark)}</div>` : ''}` : ''}
      </div>`).join('') || '<p class="mut">No applications found.</p>'}</div>`;
  },

  // UC12 Manage Members
  members() {
    const o = org(param);
    const all = DB.members.filter(m => m.o === o.id);
    const active = all.filter(m => m.status === 'active' && (uname(m.u) + ' ' + (user(m.u)?.sid || '')).toLowerCase().includes(mq.trim().toLowerCase()))
      .sort((a, b) => (isOrgAdminOf(b.u, o.id) ? 1 : 0) - (isOrgAdminOf(a.u, o.id) ? 1 : 0) || uname(a.u).localeCompare(uname(b.u)));
    const past = all.filter(m => m.status !== 'active');
    const line = m => { const st = user(m.u) || {};
      return `<div class="row"><span><b>${esc(uname(m.u))}</b><br><span class="mut">${esc(st.sid)} · ${esc(st.college)} · joined ${fmtDate(m.since)}</span></span>
        <span>${m.status !== 'active' ? `<span class="mut">${m.status === 'left' ? 'Left' : 'Removed'} ${fmtDate(m.removed)}</span>` : isOrgAdminOf(m.u, o.id) ? '<span class="tag gold">Org Admin</span>' : `<button class="btn sm no" onclick="removeMember(${m.id})">Remove</button>`}</span></div>`; };
    return `<button class="btn sm ghost" onclick="go('org',${o.id})">← Back</button><div class="ohead" style="margin:10px 0">${orgLogo(o, 48)}<h2 style="margin:0">${esc(o.name)} members (${memberCount(o.id)})</h2></div>
      <div class="filters" style="margin-bottom:12px"><input id="mq" placeholder="Search by name or student ID" value="${esc(mq)}" style="max-width:360px"></div>
      <div class="card">${active.map(line).join('') || '<p class="mut">No members found.</p>'}
      ${past.length ? `<details><summary>Past members (${past.length})</summary>${past.map(line).join('')}</details>` : ''}</div>`;
  },

  // UC09 Manage Organization Profile
  orgedit() {
    const o = org(param);
    return `<button class="btn sm ghost" onclick="go('org',${o.id})">← Back to profile</button>
      <h2>Edit ${esc(o.name)}</h2><div class="two"><div>
      <div class="card"><h3 style="margin-top:0">Profile</h3>
        <label>Description ${req}</label><textarea id="pd" rows="4" maxlength="2000">${esc(o.desc)}</textarea>${fe('pd')}
        <label>Mission and vision</label><textarea id="pm" rows="3" maxlength="2000">${esc(o.mission)}</textarea>${fe('pm')}
        <label>Contact details</label><input id="pc" maxlength="255" value="${esc(o.contact)}" placeholder="Email, Facebook page or phone">${fe('pc')}
        <label>Membership requirements</label><textarea id="pr" rows="4" maxlength="2000" placeholder="One requirement per line">${esc(o.reqs)}</textarea>${fe('pr')}
        <div class="half"><div><label>Adviser</label><input id="pa" maxlength="150" value="${esc(o.adviser)}"></div>
        <div><label>Regular meetings</label><input id="pt2" maxlength="100" value="${esc(o.meets)}"></div></div>
        <button class="btn" style="margin-top:10px" onclick="saveProfile(${o.id})">Save changes</button></div>
    </div><div>
      <div class="card"><h3 style="margin-top:0">Application submission</h3>${subBadge(o)}
        <p class="mut">When closed, students can't submit new applications. Pending applications stay and can still be reviewed.</p>
        <button class="btn ${o.sub === 'Open' ? 'no' : 'ok'}" onclick="toggleSub(${o.id})">${o.sub === 'Open' ? 'Close applications' : 'Open applications'}</button></div>
      <div class="card"><h3 style="margin-top:0">Logo</h3><div style="text-align:center">${orgLogo(o, 96)}</div>
        <label>Upload a new logo</label><input type="file" id="plogo" accept="image/png,image/jpeg,image/webp" onchange="uploadLogo(${o.id})">
        <div class="mut">PNG, JPG or WEBP, at most 2 MB.</div>${fe('plogo')}
        ${o.logo ? `<button class="btn sm ghost" onclick="removeLogo(${o.id})">Remove logo</button>` : ''}</div>
      <div class="card"><h3 style="margin-top:0">Officers</h3>
        ${o.officers.map((f, i) => `<div class="row"><span><b>${esc(f.pos)}</b><br>${esc(f.name)}</span><span>
          ${i ? `<button class="btn sm ghost" onclick="moveOfficer(${o.id},${i},-1)" title="Move up">↑</button>` : ''}
          <button class="btn sm no" onclick="delOfficer(${o.id},${i})">Remove</button></span></div>`).join('') || '<p class="mut">No officers listed yet.</p>'}
        <label>Name ${req}</label><input id="fn" maxlength="150">${fe('fn')}
        <label>Position ${req}</label><input id="fp" maxlength="100" placeholder="Secretary">${fe('fp')}
        <button class="btn sm" onclick="addOfficer(${o.id})">Add officer</button></div>
    </div></div>`;
  },

  // UC06 + UC10 Announcements and events (public; posting for Org Admins and OSA)
  anns() {
    const u = me(), mg = managed();
    const canPost = u && (u.role === 'admin' || mg.length);
    let form = '';
    if (canPost) {
      const e = editPost ? (editPost.kind === 'ann' ? DB.anns : DB.events).find(x => x.id === editPost.id) : null;
      const type = editPost ? (editPost.kind === 'ann' ? 'Announcement' : 'Event') : 'Announcement';
      const opts = (u.role === 'admin' ? '<option value="">Campus-wide (all users)</option>' : '') + mg.map(o => `<option value="${o.id}" ${e && e.o === o.id ? 'selected' : ''}>${esc(o.name)}</option>`).join('');
      form = `<div class="card" id="postform"><h3 style="margin-top:0">${e ? 'Edit post' : 'Post an announcement or event'}</h3>
        <label>For</label><select id="ao" ${e ? 'disabled' : ''}>${opts}</select>
        <label>Type</label><select id="atype" ${e ? 'disabled' : ''} onchange="$('evf').style.display=this.value==='Event'?'block':'none'">${['Announcement','Event'].map(t => `<option ${t === type ? 'selected' : ''}>${t}</option>`).join('')}</select>
        <label>Title ${req}</label><input id="at" maxlength="200" value="${esc(e?.title)}" placeholder="General assembly on Friday">${fe('at')}
        <label>Details ${type === 'Event' ? '' : req}</label><textarea id="ab" rows="4" maxlength="2000">${esc(e?.body)}</textarea>${fe('ab')}
        <div id="evf" style="display:${type === 'Event' ? 'block' : 'none'}">
          <label>Event date and time ${req}</label><input id="ed" type="datetime-local" value="${e && editPost.kind === 'ev' ? toLocalInput(e.date) : ''}">${fe('ed')}
          <label>Venue ${req}</label><input id="ep" maxlength="200" value="${esc(e?.place)}" placeholder="College lobby">${fe('ep')}</div>
        <button class="btn" onclick="savePost()">${e ? 'Save changes' : 'Post'}</button> ${e ? `<button class="btn ghost" onclick="editPost=null;render()">Cancel</button>` : ''}</div>`;
    }
    return `<h2>Announcements and events</h2><div class="two"><div>${DB.anns.map(a => annCard(a, true)).join('') || '<div class="card"><p class="mut">No announcements yet.</p></div>'}</div>
      <div>${form}<div class="card"><h3 style="margin-top:0">Upcoming events</h3>${eventList(upcoming(() => true), true)}</div></div></div>`;
  },

  notifs() {
    const u = me(), list = DB.notifs.filter(n => n.u === u.id).sort((a, b) => new Date(b.date) - new Date(a.date));
    const h = `<h2>Notifications</h2><div class="card">${list.map(n => `<div class="row" style="${n.read ? '' : 'font-weight:600'}"><span>${n.read ? '' : '● '}${PAGE_LINK.test(n.link || '') && V[n.link] ? `<a href="#" onclick="go('${n.link}');return false">${esc(n.msg)}</a>` : esc(n.msg)}</span><span class="mut">${fmt(n.date)}</span></div>`).join('') || '<p class="mut">You have no notifications.</p>'}</div>`;
    setTimeout(() => markRead(list.filter(n => !n.read).map(n => n.id)));
    return h;
  },

  // UC13 Manage Organizations (OSA Admin)
  admin() {
    const e = editOrg ? org(editOrg) : null;
    const eligible = DB.users.filter(u => u.role === 'student' && u.active).sort((a, b) => a.last.localeCompare(b.last));
    return `<h2>Manage organizations</h2><div class="two"><div>
      <div class="card">${DB.orgs.map(o => `<div class="row"><span class="ohead">${orgLogo(o, 34)}<span><b>${esc(o.name)}</b><br><span class="mut">${esc(o.col)} · ${esc(o.cat)} · ${memberCount(o.id)} members</span><br>${subBadge(o)}</span></span>
        <span style="white-space:nowrap"><button class="btn sm ghost" onclick="editOrg=${o.id};render();window.scrollTo(0,0)">Edit</button> <button class="btn sm ghost" onclick="go('orgedit',${o.id})">Profile and logo</button> <button class="btn sm ${o.active ? 'no' : 'ok'}" onclick="toggleOrg(${o.id})">${o.active ? 'Deactivate' : 'Reactivate'}</button></span></div>`).join('')}</div>
      <div class="card"><h3 style="margin-top:0">Org Admin assignments</h3>${DB.orgAdmins.map(x => `<div class="row"><span><b>${esc(uname(x.u))}</b><br><span class="mut">${esc(org(x.o)?.name)}</span></span><button class="btn sm no" onclick="removeOrgAdmin(${x.u},${x.o})">Remove</button></div>`).join('') || '<p class="mut">No Org Admins assigned.</p>'}</div>
      </div><div>
      <div class="card"><h3 style="margin-top:0">${e ? 'Edit organization' : 'Add a recognized organization'}</h3>
        <label>Name ${req}</label><input id="on" maxlength="150" value="${esc(e?.name)}">${fe('on')}
        <label>Acronym</label><input id="oa" maxlength="10" value="${esc(e?.ac)}" placeholder="Used for the logo, e.g. ITS">
        <label>College</label><select id="ocol">${ORG_COLLEGES.map(c => `<option ${e && e.col === c ? 'selected' : ''}>${esc(c)}</option>`).join('')}</select>
        <label>Category ${req}</label><select id="oc"><option value="">Select</option>${DB.cats.map(c => `<option ${e && e.cat === c ? 'selected' : ''}>${c}</option>`).join('')}</select>${fe('oc')}
        <label>Description ${req}</label><textarea id="od" rows="3" maxlength="2000">${esc(e?.desc)}</textarea>${fe('od')}
        <label>Contact details</label><input id="ocon" maxlength="255" value="${esc(e?.contact)}">
        <button class="btn" style="margin-top:10px" onclick="saveOrg()">${e ? 'Save changes' : 'Add organization'}</button> ${e ? `<button class="btn ghost" style="margin-top:10px" onclick="editOrg=null;render()">Cancel</button>` : ''}</div>
      <div class="card"><h3 style="margin-top:0">Assign an Org Admin</h3><p class="mut">The student keeps their Student account and can manage the selected organization.</p>
        <label>Student</label><select id="fu"><option value="">Select</option>${eligible.map(u => `<option value="${u.id}">${esc(u.last)}, ${esc(u.first)} (${esc(u.sid)})</option>`).join('')}</select>${fe('fu')}
        <label>Organization</label><select id="fo">${DB.orgs.filter(o => o.active).map(o => `<option value="${o.id}">${esc(o.name)}</option>`).join('')}</select>
        <label>Position shown on the profile</label><input id="fpos" maxlength="100" placeholder="President">
        <button class="btn" style="margin-top:10px" onclick="assignOrgAdmin()">Assign</button></div>
      </div></div>`;
  },

  // UC14 Manage User Accounts (OSA Admin)
  users() {
    const term = uq.trim().toLowerCase();
    const list = DB.users.filter(u => (!ur || roleLabel(u) === ur) && (!us || (us === 'Active') === u.active)
      && (u.first + ' ' + u.last + ' ' + u.sid + ' ' + u.email).toLowerCase().includes(term))
      .sort((a, b) => a.last.localeCompare(b.last));
    const self = me().id;
    return `<h2>User accounts</h2>
      <div class="filters" style="margin-bottom:12px"><input id="uq" placeholder="Search by name, student ID or email" value="${esc(uq)}" style="flex:1;min-width:220px">
        <select id="ur" style="width:160px"><option value="">All roles</option>${['Student','Org Admin','OSA Admin'].map(r => `<option ${ur === r ? 'selected' : ''}>${r}</option>`).join('')}</select>
        <select id="us" style="width:140px"><option value="">All statuses</option>${['Active','Inactive'].map(s => `<option ${us === s ? 'selected' : ''}>${s}</option>`).join('')}</select></div>
      <p class="mut">${list.length} account${list.length === 1 ? '' : 's'}</p>
      <div class="card">${list.map(u => { const orgs = DB.orgAdmins.filter(x => x.u === u.id).map(x => org(x.o)?.ac).join(', ');
        return `<div class="row"><span><b>${esc(u.last)}, ${esc(u.first)}</b> <span class="tag">${roleLabel(u)}</span>${u.active ? '' : ' <span class="tag inactive">Inactive</span>'}<br>
          <span class="mut">${esc(u.sid || 'No student ID')} · ${esc(u.email)}${u.college ? ' · ' + esc(u.college) : ''}${orgs ? ' · manages ' + esc(orgs) : ''}</span></span>
          <span style="white-space:nowrap">${u.id === self ? '<span class="mut">This is you</span>' : `
            <button class="btn sm ${u.active ? 'no' : 'ok'}" onclick="setActive(${u.id},${!u.active})">${u.active ? 'Deactivate' : 'Activate'}</button>
            <button class="btn sm ghost" onclick="setRole(${u.id},'${u.role === 'admin' ? 'student' : 'admin'}')">${u.role === 'admin' ? 'Make Student' : 'Make OSA Admin'}</button>`}</span></div>`; }).join('') || '<p class="mut">No accounts match your search.</p>'}</div>`;
  }
};
// ---------------------------------------------------------------------
// Actions. Each one changes Supabase; the RLS policies and database
// functions decide whether it's allowed. The checks here only give
// friendlier messages.
// ---------------------------------------------------------------------
async function login() {                                       // UC02
  clearErr();
  const email = $('le').value.trim().toLowerCase(), pw = $('lp').value;
  if (!email) return setErr('le', 'Enter your email.');
  if (!pw) return setErr('lp', 'Enter your password.');
  $('lbtn').disabled = true;
  const { error } = await sb.auth.signInWithPassword({email, password: pw});
  if (error) {
    $('lbtn').disabled = false;
    $('err').textContent = /not confirmed/i.test(error.message) ? 'Please confirm your email first. Check your inbox for the link.'
      : /rate limit|too many/i.test(error.message) ? 'Too many attempts. Wait a minute and try again.'
      : /fetch|network/i.test(error.message) ? errText(error)
      : 'Invalid email or password.';                          // NFR-002.6: same message either way
    return;
  }
  try { await loadAll(); } catch (e) { showLoadError(e); return; }
  const u = me();
  if (!u || !u.active) {
    await sb.auth.signOut(); await loadAll(); render();
    $('err').textContent = u ? 'This account is deactivated. Please contact the Office of Student Affairs.' : 'Your profile could not be found. Please contact the Office of Student Affairs.';
    return;
  }
  flash('Welcome back, ' + u.first);
  const back = returnTo; returnTo = null;
  if (back) go(back.p, back.x); else go('dash');
}

async function logout() {
  await sb.auth.signOut();
  try { await loadAll(); } catch (e) { showLoadError(e); return; }
  go('home');
}

async function register() {                                    // UC01
  clearErr();
  const f = $('rf').value.trim(), l = $('rl').value.trim(), s = $('rs').value.trim(), c = $('rc').value,
    e = $('re').value.trim(), p = $('rp').value, p2 = $('rp2').value, ok = $('rcons').checked;
  let good = true;
  if (!f) good = setErr('rf', 'Enter your first name.');
  if (!l) good = setErr('rl', 'Enter your last name.');
  if (!/^\d{4}-\d{4}$/.test(s)) good = setErr('rs', 'Use the format 2024-0001.');
  if (!c) good = setErr('rc', 'Select your college.');
  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(e)) good = setErr('re', 'Enter a valid email address.');
  if (p.length < 8) good = setErr('rp', 'Use at least 8 characters.');
  if (p !== p2) good = setErr('rp2', 'Passwords don\'t match.');
  if (!ok) good = setErr('rcons', 'You need to agree before creating an account.');
  if (!good) return;
  $('rbtn').disabled = true;
  const { data, error } = await sb.auth.signUp({
    email: e, password: p,
    options: {
      data: {first_name: f, last_name: l, student_id: s, college: c, privacy_consent: true},
      emailRedirectTo: location.origin + location.pathname
    }
  });
  $('rbtn').disabled = false;
  if (error) {
    if (/database error/i.test(error.message)) return setErr('rs', 'This student ID is already registered.');
    if (/already registered|already exists/i.test(error.message)) return setErr('re', 'This email is already registered.');
    if (/password/i.test(error.message)) return setErr('rp', error.message);
    flash(errText(error), true); return;
  }
  if (data.user && data.user.identities && data.user.identities.length === 0) return setErr('re', 'This email is already registered.');
  if (data.session) {                                          // email confirmation is off
    try { await loadAll(); } catch (err) { showLoadError(err); return; }
    flash('Account created. Welcome, ' + f + '!'); go('dash'); return;
  }
  flash('Account created. Check your email for a confirmation link, then log in.');
  await go('login');
  $('le').value = e;
}

function applyBlock(u, o) {                                    // FR-012, BR-01, BR-07, BR-17
  if (!o) return 'This organization doesn\'t exist.';
  if (!u || u.role !== 'student') return 'Only student accounts can apply for membership.';
  if (!o.active) return 'This organization is inactive.';
  if (o.sub !== 'Open') return o.name + ' is not accepting applications right now.';
  if (isMember(u.id, o.id)) return 'You\'re already a member of ' + o.name + '.';
  if (DB.apps.some(a => a.u === u.id && a.o === o.id && a.s === 'pending')) return 'You already have a pending application to ' + o.name + '.';
  return null;
}

async function submitApp(oid) {                                // UC07
  clearErr();
  const u = me(), o = org(oid);
  const block = applyBlock(u, o);
  if (block) { flash(block, true); go('org', oid); return; }
  const y = $('ay').value, p = $('ap').value.trim(), n = $('an').value.replace(/[\s-]/g, ''), r = $('ar').value.trim();
  let good = true;
  if (!y) good = setErr('ay', 'Select your year level.');
  if (!p) good = setErr('ap', 'Enter your program.');
  if (!/^(09|\+639)\d{9}$/.test(n)) good = setErr('an', 'Enter a valid mobile number, e.g. 09171234567.');
  if (r.length < 10) good = setErr('ar', 'Write at least a short sentence (10 characters).');
  if (!good) return;
  await act(async () => {
    const res = await sb.from('membership_applications').insert({organization_id: oid, year_level: y, program: p,
      contact_number: n, reason_for_joining: r});
    if (res.error && /row-level security/i.test(res.error.message)) return refuse(o.name + ' is not accepting applications right now.');
    must(res);
  }, 'Application submitted. You\'ll be notified once it\'s reviewed.', () => go('myapps'));
}

async function withdraw(id) {
  const a = DB.apps.find(x => x.id === id);
  if (!a || a.s !== 'pending' || a.u !== me().id) return;
  if (!confirm('Withdraw your application to ' + org(a.o).name + '?')) return;
  await act(async () => {
    if (!must(await sb.rpc('withdraw_application', {p_app_id: id}))) return refuse('This application can no longer be withdrawn.');
  }, 'Application withdrawn');
}

async function decide(id, ok) {                                // FR-019, FR-020, FR-021
  const a = DB.apps.find(x => x.id === id);
  if (!a || !canManage(a.o)) return;
  const remark = ($('rm_' + id)?.value || '').trim().slice(0, 500);
  await act(async () => {
    const done = must(await sb.rpc(ok ? 'approve_application' : 'reject_application', {p_app_id: id, p_remark: remark || null}));
    if (!done) return refuse('This application was already decided.');
  }, 'Application ' + (ok ? 'approved' : 'rejected'));
}

async function removeMember(id) {                              // FR-022, BR-10
  const m = DB.members.find(x => x.id === id);
  if (!m || !canManage(m.o)) return;
  if (!confirm('Remove ' + uname(m.u) + ' from ' + org(m.o).name + '? The record is kept as history.')) return;
  await act(async () => {
    if (!must(await sb.rpc('remove_member', {p_member_id: id}))) return refuse('This member can\'t be removed.');
  }, 'Member removed');
}
async function leaveOrg(id) {
  const m = DB.members.find(x => x.id === id);
  if (!m || m.u !== me().id) return;
  const name = org(m.o).name;
  if (!confirm('Leave ' + name + '?')) return;
  await act(async () => {
    if (!must(await sb.rpc('leave_org', {p_member_id: id}))) return refuse('You can\'t leave ' + name + '.');
  }, 'You left ' + name);
}

async function toggleSub(id) {                                 // FR-032
  const o = org(id);
  if (!canEditOrg(id)) return;
  const next = o.sub === 'Open' ? 'Closed' : 'Open';
  if (!confirm((next === 'Closed' ? 'Close' : 'Open') + ' applications for ' + o.name + '?')) return;
  await act(async () => { must(await sb.from('organizations').update({submission_status: next}).eq('organization_id', id)); },
    o.name + ' is now ' + (next === 'Open' ? 'accepting applications' : 'not accepting applications'));
}

async function saveProfile(id) {                               // FR-015
  if (!canEditOrg(id)) return;
  clearErr();
  const d = $('pd').value.trim();
  if (!d) return setErr('pd', 'A description is required.');
  const upd = {description: d, mission_vision: $('pm').value.trim() || null, contact_details: $('pc').value.trim() || null,
    membership_requirements: $('pr').value.trim() || null, adviser: $('pa').value.trim() || null,
    meeting_schedule: $('pt2').value.trim() || null};
  await act(async () => { must(await sb.from('organizations').update(upd).eq('organization_id', id)); },
    'Profile saved', () => go('org', id));
}
function uploadLogo(id) {
  if (!canEditOrg(id)) return;
  clearErr();
  const f = $('plogo').files[0];
  if (!f) return;
  if (!['image/png', 'image/jpeg', 'image/webp'].includes(f.type)) return setErr('plogo', 'Only PNG, JPG or WEBP files are allowed.');
  if (f.size > 2 * 1024 * 1024) return setErr('plogo', 'The file is larger than 2 MB.');
  resizeImage(f, 256, url => act(async () => {
    const blob = await (await fetch(url)).blob();
    const path = id + '/' + Date.now() + (blob.type === 'image/png' ? '.png' : '.jpg');
    must(await sb.storage.from('org-logos').upload(path, blob, {contentType: blob.type}));
    const publicUrl = sb.storage.from('org-logos').getPublicUrl(path).data.publicUrl;
    must(await sb.from('organizations').update({logo_path: publicUrl}).eq('organization_id', id));
  }, 'Logo updated'));
}
async function removeLogo(id) {
  if (!canEditOrg(id)) return;
  await act(async () => { must(await sb.from('organizations').update({logo_path: null}).eq('organization_id', id)); }, 'Logo removed');
}
async function addOfficer(id) {
  if (!canEditOrg(id)) return;
  clearErr();
  const n = $('fn').value.trim(), p = $('fp').value.trim();
  let good = true;
  if (!n) good = setErr('fn', 'Enter a name.');
  if (!p) good = setErr('fp', 'Enter a position.');
  if (!good) return;
  const order = org(id).officers.reduce((mx, f) => Math.max(mx, f.order + 1), 0);
  await act(async () => {
    must(await sb.from('officers').insert({organization_id: id, officer_name: n, position: p, display_order: order}));
  }, 'Officer added');
}
async function delOfficer(id, i) {
  const f = org(id).officers[i];
  if (!f || !canEditOrg(id) || !confirm('Remove this officer from the profile?')) return;
  await act(async () => { must(await sb.from('officers').delete().eq('officer_id', f.id)); }, 'Officer removed');
}
async function moveOfficer(id, i, d) {
  if (!canEditOrg(id)) return;
  const l = org(id).officers.slice();
  [l[i], l[i + d]] = [l[i + d], l[i]];
  await act(async () => {
    await Promise.all(l.map((f, k) => sb.from('officers').update({display_order: k}).eq('officer_id', f.id).then(must)));
  });
}

function startEdit(kind, id) { page = 'anns'; editPost = {kind, id}; render(); $('postform')?.scrollIntoView({behavior:'smooth'}); }
async function savePost() {                                    // FR-016, FR-017
  clearErr();
  const t = $('at').value.trim(), b = $('ab').value.trim();
  const type = editPost ? (editPost.kind === 'ann' ? 'Announcement' : 'Event') : $('atype').value;
  let good = true, when = null, place = '';
  if (!t) good = setErr('at', 'Enter a title.');
  if (type === 'Announcement' && !b) good = setErr('ab', 'Enter the details.');
  if (type === 'Event') {
    const d = $('ed').value; place = $('ep').value.trim();
    if (!d) good = setErr('ed', 'Choose a date and time.');
    else if (!editPost && new Date(d) < new Date()) good = setErr('ed', 'Choose a future date.');
    else when = new Date(d).toISOString();
    if (!place) good = setErr('ep', 'Enter a venue.');
  }
  if (!good) return;
  if (editPost) {
    const p = (editPost.kind === 'ann' ? DB.anns : DB.events).find(x => x.id === editPost.id);
    if (!p || !canEditPost(p)) return;
    const upd = {title: t, details: b || null};
    if (editPost.kind === 'ev') { upd.event_date = when; upd.venue = place; }
    await act(async () => { must(await sb.from('announcements').update(upd).eq('announcement_id', p.id)); editPost = null; }, 'Changes saved');
    return;
  }
  const ov = $('ao').value, o = ov ? +ov : null;
  if (o ? !canManage(o) : !isOsa()) return;
  await act(async () => {
    must(await sb.from('announcements').insert({organization_id: o, post_type: type, title: t, details: b || null,
      event_date: when, venue: place || null}));
  }, type + ' posted');
}
async function delPost(kind, id) {
  const p = (kind === 'ann' ? DB.anns : DB.events).find(x => x.id === id);
  if (!p || !canEditPost(p) || !confirm('Delete "' + p.title + '"? This can\'t be undone.')) return;
  await act(async () => { must(await sb.from('announcements').delete().eq('announcement_id', id)); editPost = null; }, 'Deleted');
}

async function saveOrg() {                                     // FR-024, FR-025
  if (!isOsa()) return;
  clearErr();
  const n = $('on').value.trim(), c = $('oc').value, d = $('od').value.trim();
  let good = true;
  if (!n) good = setErr('on', 'Enter the organization name.');
  else if (DB.orgs.some(o => o.name.toLowerCase() === n.toLowerCase() && o.id !== editOrg)) good = setErr('on', 'An organization with this name already exists.');
  if (!c) good = setErr('oc', 'Choose a category.');
  if (!d) good = setErr('od', 'Enter a description.');
  if (!good) return;
  const ac = $('oa').value.trim().toUpperCase() || n.split(/\s+/).map(w => w[0]).join('').toUpperCase().slice(0, 4);
  const row = {organization_name: n, acronym: ac, category_id: DB.catIds[c], college: $('ocol').value,
    description: d, contact_details: $('ocon').value.trim() || null};
  if (editOrg) {
    const id = editOrg;
    await act(async () => { must(await sb.from('organizations').update(row).eq('organization_id', id)); editOrg = null; }, 'Organization updated');
    return;
  }
  row.founded_year = new Date().getFullYear();
  await act(async () => { must(await sb.from('organizations').insert(row)); }, 'Organization added');
}
async function toggleOrg(id) {                                 // FR-026, BR-11
  if (!isOsa()) return;
  const o = org(id);
  if (!confirm((o.active ? 'Deactivate ' : 'Reactivate ') + o.name + '?' + (o.active ? ' It will be hidden from students, but its data is kept.' : ''))) return;
  await act(async () => {
    must(await sb.from('organizations').update({status: o.active ? 'Inactive' : 'Active'}).eq('organization_id', id));
  }, o.name + (o.active ? ' deactivated' : ' reactivated'));
}
async function assignOrgAdmin() {                              // FR-027
  if (!isOsa()) return;
  clearErr();
  const u = +$('fu').value, o = +$('fo').value, pos = $('fpos').value.trim();
  if (!u) return setErr('fu', 'Choose a student.');
  if (isOrgAdminOf(u, o)) return setErr('fu', 'This student already manages that organization.');
  await act(async () => {
    if (!must(await sb.rpc('assign_org_admin', {p_user_id: u, p_org_id: o, p_position: pos || null})))
      return refuse('This student can\'t be assigned to that organization.');
  }, uname(u) + ' can now manage ' + org(o).name);
}
async function removeOrgAdmin(u, o) {
  if (!isOsa() || !confirm('Remove ' + uname(u) + ' as Org Admin of ' + org(o).name + '?')) return;
  await act(async () => {
    if (!must(await sb.rpc('remove_org_admin', {p_user_id: u, p_org_id: o}))) return refuse('That assignment no longer exists.');
  }, 'Assignment removed');
}

async function setActive(id, v) {                              // FR-029
  if (!isOsa()) return;
  if (id === me().id) { flash('You can\'t deactivate your own account.', true); return; }
  const u = user(id);
  if (!confirm((v ? 'Activate ' : 'Deactivate ') + u.first + ' ' + u.last + '?')) return;
  await act(async () => {
    if (!must(await sb.rpc('set_user_status', {p_user_id: id, p_status: v ? 'Active' : 'Inactive'}))) return refuse('The account could not be changed.');
  }, 'Account ' + (v ? 'activated' : 'deactivated'));
}
async function setRole(id, role) {                             // FR-030, BR-13
  if (!isOsa()) return;
  const u = user(id), label = role === 'admin' ? 'OSA Admin' : 'Student';
  if (!confirm('Change ' + u.first + ' ' + u.last + ' to ' + label + '?')) return;
  await act(async () => {
    if (!must(await sb.rpc('set_user_role', {p_user_id: id, p_role: label}))) return refuse('You can\'t demote the last active OSA Admin.');
  }, 'Role updated');
}

function savePhoto() {                                      // OSA: campus gallery
  if (!isOsa()) return;
  clearErr();
  const f = $('pf').files[0], t = $('pt').value.trim(), c = $('pc2').value.trim();
  const id = editPhoto;
  let good = true;
  if (!id && !f) good = setErr('pf', 'Choose a picture.');
  if (f && !['image/png', 'image/jpeg', 'image/webp'].includes(f.type)) good = setErr('pf', 'Only PNG, JPG or WEBP files are allowed.');
  else if (f && f.size > 5 * 1024 * 1024) good = setErr('pf', 'The file is larger than 5 MB.');
  if (!t) good = setErr('pt', 'Enter a title.');
  if (!good) return;
  $('pbtn').disabled = true;
  const save = url => act(async () => {
    const row = {title: t, caption: c || null};
    let oldPath = null;
    if (url) {
      const blob = await (await fetch(url)).blob();
      const path = Date.now() + (blob.type === 'image/png' ? '.png' : '.jpg');
      must(await sb.storage.from('campus-photos').upload(path, blob, {contentType: blob.type}));
      row.image_url = sb.storage.from('campus-photos').getPublicUrl(path).data.publicUrl;
      row.storage_path = path;
      if (id) oldPath = DB.photos.find(x => x.id === id)?.path;
    }
    if (id) must(await sb.from('campus_photos').update(row).eq('photo_id', id));
    else must(await sb.from('campus_photos').insert(row));
    if (oldPath) await sb.storage.from('campus-photos').remove([oldPath]);   // replaced picture
    editPhoto = null;
  }, id ? 'Photo updated' : 'Photo added').finally(() => { if ($('pbtn')) $('pbtn').disabled = false; });
  if (f) resizeImage(f, 1600, save); else save(null);
}
async function delPhoto(id) {
  const p = DB.photos.find(x => x.id === id);
  if (!p || !isOsa() || !confirm('Delete the photo "' + p.title + '"?')) return;
  await act(async () => {
    must(await sb.from('campus_photos').delete().eq('photo_id', id));
    if (p.path) await sb.storage.from('campus-photos').remove([p.path]);
    if (editPhoto === id) editPhoto = null;
  }, 'Photo deleted');
}

function markRead(ids) {                                       // FR-031
  if (!ids.length) return;
  sb.from('notifications').update({is_read: true}).in('notification_id', ids).then(({ error }) => {
    if (error) { console.error(error); return; }
    DB.notifs.forEach(n => { if (ids.includes(n.id)) n.read = true; });
    nav();
  });
}

function showLoadError(e) {
  console.error(e);
  const m = e && e.code === 'PGRST205'
    ? 'The database isn\'t set up yet. Run database/msu_iorg_supabase.sql in the Supabase SQL Editor.'
    : errText(e);
  $('view').innerHTML = `<div class="card"><h2 style="margin-top:0">Can't load MSU iOrg</h2><p>${esc(m)}</p><button class="btn" onclick="location.reload()">Try again</button></div>`;
}

// ---------------------------------------------------------------------
// Router with access checks (FR-004, BR-02, BR-03). These only decide
// which screen to show; the database enforces the real rules.
// ---------------------------------------------------------------------
function render() {
  let u = me();
  if (u && !u.active) {
    DB.session = null; u = null; sb.auth.signOut();
    flash('Your account was deactivated. Please contact the Office of Student Affairs.', true);
  }
  const needLogin = ['dash','myapps','apply','apps','members','orgedit','admin','users','notifs'];
  if (!u && needLogin.includes(page)) { returnTo = {p: page, x: param}; page = 'login'; }
  if (u && (page === 'login' || page === 'register')) page = 'dash';
  if (u && ['myapps','apply'].includes(page) && u.role !== 'student') page = 'dash';
  if (u && page === 'apps' && (!managed().length || (param && !canManage(param)))) page = 'dash';
  if (u && page === 'members' && !canManage(param)) page = 'dash';
  if (u && page === 'orgedit' && !canEditOrg(param)) page = 'dash';
  if (u && ['admin','users'].includes(page) && u.role !== 'admin') page = 'dash';
  if (page === 'apply' && !org(param)) page = 'orgs';
  const html = V[page]();
  nav();
  $('view').innerHTML = html;
  const live = {q: v => q = v, uq: v => uq = v, mq: v => mq = v};
  Object.keys(live).forEach(k => { const el = $(k); if (el) el.oninput = e => { live[k](e.target.value); render(); const n = $(k); n.focus(); n.setSelectionRange(n.value.length, n.value.length); }; });
  const pick = {cf: v => cf = v, cc: v => cc = v, ur: v => ur = v, us: v => us = v, af: v => af = v};
  Object.keys(pick).forEach(k => { const el = $(k); if (el) el.onchange = e => { pick[k](e.target.value); render(); }; });
}

(async function start() {
  $('yr').textContent = new Date().getFullYear();
  nav();
  $('view').innerHTML = '<div class="card"><p class="mut">Loading…</p></div>';
  try { await loadAll(); } catch (e) { showLoadError(e); return; }
  render();
})();
