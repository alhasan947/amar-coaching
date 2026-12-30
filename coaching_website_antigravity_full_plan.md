# Coaching Management Website — সম্পূর্ণ Project Plan ও Antigravity Prompt Guide

> **উদ্দেশ্য:** Google Antigravity-এর Free plan ব্যবহার করে একটি private, login-protected Coaching Management Website তৈরি করা। এই ডকুমেন্টটি Antigravity-তে project brief, page specification, database plan, security rules, এবং ধাপে ধাপে build prompts হিসেবে ব্যবহার করা যাবে।

---

## 1. Project Overview

### 1.1 Project name
**Coaching Management System**  
Website-এ নির্দিষ্ট Coaching-এর নাম দেখাতে হবে। Coaching-এর নাম এখনো নির্ধারিত না হলে `YOUR_COACHING_NAME` placeholder ব্যবহার করবে; নিজে থেকে কোনো নাম বানাবে না।

### 1.2 Website-এর উদ্দেশ্য
- Coaching-এর Admin শিক্ষার্থী, Batch, Fee Payment এবং Notice পরিচালনা করবেন।
- Student নিজের account-এ Login করে Dashboard, Fee Details, Notice এবং Profile দেখতে পারবে।
- Website Public Internet-এ host হবে, কিন্তু Login ছাড়া কোনো private data বা dashboard দেখা যাবে না।
- এটি একটি single-coaching-center system; একাধিক coaching/tenant দরকার নেই।

### 1.3 User roles
1. **Admin** — একটি predefined Admin account; Admin নিজে account registration করতে পারবে না।
2. **Student** — account Admin তৈরি করবেন; Student নিজে registration করতে পারবে না।

### 1.4 Core limits
- সর্বোচ্চ **১০টি Batch**।
- প্রতিটি Batch-এর প্রাথমিক Student capacity **৩০ জন**।
- Admin প্রয়োজন হলে কোনো Batch-এর capacity ৩০-এর বেশি করতে পারবে।
- ১০টি Batch × ৩০ জন = প্রাথমিকভাবে ৩০০ জনের capacity; capacity বাড়ালে মোট সংখ্যা বাড়তে পারে।
- Currency: **BDT (৳)**।
- Fee হিসাব Calendar Month অনুযায়ী হবে; Academic Session ভিত্তিক নয়।

---

## 2. Technology & Architecture

### 2.1 Recommended stack
- **Frontend:** Next.js (App Router) + TypeScript
- **Styling:** Tailwind CSS
- **UI:** Accessible reusable components; প্রয়োজনে shadcn/ui
- **Backend / Database / Authentication:** Supabase
- **Database:** PostgreSQL via Supabase
- **Deployment:** Vercel-এর Free tier বা সমমানের free hosting, সঙ্গে Supabase Free tier—প্রতিটি service-এর বর্তমান Free-tier limits যাচাই করে ব্যবহার করতে হবে।
- **Version control:** Git; project শুরুতেই Git repository তৈরি করতে হবে।

> Antigravity-কে বলবে Free plan-এ সম্ভব এমন architecture বেছে নিতে। কোনো paid API, paid database, paid UI service বা paid hosting বাধ্যতামূলক করা যাবে না। Free-tier quota ও deployment limits পরিবর্তন হতে পারে—কোনো feature বানানোর আগে বর্তমান limit যাচাই করতে বলবে। Free-tier সীমা অতিক্রম করলে খরচ হবে এমন কোনো service স্বয়ংক্রিয়ভাবে চালু করবে না।

### 2.2 Important architecture rules
- Database access শুধু frontend-এ লুকিয়ে রাখলেই নিরাপদ হয় না; Supabase Row Level Security (RLS) এবং server-side authorization বাধ্যতামূলক।
- Supabase `service_role` key কখনো browser/client bundle-এ রাখা যাবে না।
- Secret/API key `.env.local`-এ থাকবে; `.env.example`-এ শুধু placeholder থাকবে।
- Password কখনো plaintext-এ সংরক্ষণ করা যাবে না। Supabase Auth ব্যবহার করে password hashing/authentication পরিচালনা করতে হবে।
- Admin-এর জন্য একটি predefined account seed/setup process দিয়ে তৈরি করতে হবে। Admin credential source code-এ hardcode বা Git-এ commit করা যাবে না।
- Student login-এর UI-তে Student ID + Password থাকবে। Supabase Auth-এর জন্য প্রয়োজন হলে Student ID-কে internal email-like login identifier-এ securely map করতে হবে; UI-তে Student-কে email দিতে বলা যাবে না।
- Student ID unique হবে; duplicate ID database constraint দিয়ে আটকাতে হবে।
- Student-এর role server/database থেকে যাচাই করতে হবে; user নিজে role পরিবর্তন করতে পারবে না।
- সব private route server-side protected হবে।
- All dates/times database-এ consistent timezone strategy-তে সংরক্ষণ করতে হবে; UI-তে Bangladesh local time (Asia/Dhaka) দেখাতে হবে।
- টাকা floating-point হিসেবে নয়; BDT amount-এর জন্য integer পয়সা অথবা fixed-precision numeric ব্যবহার করতে হবে। UI-তে ৳ format দেখাতে হবে।

---

## 3. Visual Design System

### 3.1 Overall style
**Minimal & Elegant**
- Primary accent: Sage Green
- Main background: Off-white
- Secondary surface: Light Gray
- Cards: Soft White
- Text: High-contrast dark gray
- Rounded cards, subtle borders/shadows, clean spacing
- Avoid clutter, oversized decoration, unnecessary gradients, and excessive animations.

### 3.2 Light and Dark themes
- Light Mode ও Dark Mode দুটোই থাকবে।
- User নিজের পছন্দের theme নির্বাচন করতে পারবে।
- Theme preference মনে রাখতে হবে (authenticated user preference; প্রয়োজনে local preference fallback)।
- Light theme: off-white background, sage-green accent, soft-white cards।
- Dark theme: soft charcoal background, muted green accent, dark-gray surfaces।
- Text contrast ও accessibility নিশ্চিত করতে হবে।

### 3.3 Responsive behavior
- Desktop: fixed left sidebar + content area।
- Tablet: compact/collapsible sidebar।
- Mobile: sidebar drawer বা compact navigation; content single-column।
- Tables mobile-এ horizontally scrollable বা card layout-এ রূপান্তরিত হবে।
- কোনো page horizontal overflow করবে না।

### 3.4 Language
- বাংলা ও English language switcher থাকবে।
- সব navigation, labels, buttons, validation messages, empty states, status labels এবং core content দুই ভাষায় অনুবাদযোগ্য হবে।
- Default language বাংলা রাখা যেতে পারে।
- User-এর language preference সংরক্ষণ করতে হবে।

### 3.5 Branding
- Coaching-এর নাম Login page এবং sidebar-এ দেখাবে।
- Logo দরকার নেই।
- আলাদা Welcome Banner থাকবে না।
- Footer copyright থাকবে না।
- Fixed Welcome Message থাকবে; Admin এটি edit করতে পারবে না।
- Support/Contact section থাকবে না।

### 3.6 Loading and feedback
- Loading indicator: minimal spinner।
- Form submit হলে loading state দেখাতে হবে।
- Success/error toast বা inline feedback দেখাতে হবে।
- Destructive action-এর আগে confirmation dialog বাধ্যতামূলক।
- Empty state ও error state সুন্দরভাবে দেখাতে হবে।

---

## 4. Route Map & Navigation

### 4.1 Public route
- `/login` — Admin ও Student উভয়ের জন্য একই Login page।

### 4.2 Student routes
- `/student/dashboard`
- `/student/fees`
- `/student/notices`
- `/student/profile`
- `/student/change-password`

**Student sidebar order**
1. Dashboard
2. Fee Related
3. Notice Board
4. My Profile
5. Change Password

Student sidebar-এ আলাদা Logout button থাকবে না—সর্বশেষ সিদ্ধান্ত অনুযায়ী। Browser বন্ধ করলেই session সঙ্গে সঙ্গে শেষ হয় না; তাই নিরাপদ session expiration এবং ১ ঘণ্টা inactivity timeout implement করতে হবে। Session timeout-এর পর Login page-এ redirect করবে।

### 4.3 Admin routes
- `/admin/dashboard`
- `/admin/students`
- `/admin/batches`
- `/admin/fees`
- `/admin/notices`
- `/admin/profile`
- `/admin/change-password`
- `/admin/backup`

**Admin sidebar order**
1. Dashboard
2. Student Management
3. Batch Management
4. Fee Management
5. Notice Management
6. My Profile
7. Change Password
8. Backup

Admin sidebar-এও আলাদা Logout button থাকবে না—সর্বশেষ সিদ্ধান্ত অনুযায়ী। নিরাপদ session expiration এবং ১ ঘণ্টা inactivity timeout থাকবে।

### 4.4 Route protection
- Logged-out visitor `/admin/*` বা `/student/*` খুলতে পারবে না।
- Student `/admin/*` access করতে পারবে না।
- Admin `/student/*`-এ student হিসেবে প্রবেশ করতে পারবে না; Admin routes-এ থাকবে।
- Login-এর পর role অনুযায়ী redirect:
  - Admin → `/admin/dashboard`
  - Student → `/student/dashboard`
- Unauthorized access হলে নিরাপদ redirect/403 state দেখাবে।
- UI hide করাই যথেষ্ট নয়; প্রতিটি server action এবং database query-তেও role/ownership যাচাই করতে হবে।

---

## 5. Detailed Page Specifications

# 5A. Login Page — `/login`

### Sections
1. Coaching name at top of login card.
2. Language switcher (বাংলা / English)।
3. Theme toggle (Light / Dark)।
4. Student ID input।
5. Password input with show/hide control।
6. Login button।
7. Validation/error message area।

### Behavior
- একই form দিয়ে Admin ও Student login করবে।
- Student ID + Password ব্যবহার হবে।
- Role database/auth record থেকে নির্ধারণ হবে; login form-এ role নির্বাচন থাকবে না।
- সফল login-এর পর role অনুযায়ী redirect।
- ভুল credential হলে generic error দেখাবে; account আছে কি নেই তা প্রকাশ করবে না।
- Blocked Student login করতে পারবে না; উপযুক্ত generic message দেখাবে।
- Student password reset link থাকবে না।
- Admin-এর password recovery email-based হবে। Recovery flow কেবল Admin account-এর জন্য কাজ করবে।
- Login page-এ public registration link থাকবে না।

# 5B. Student Dashboard — `/student/dashboard`

### Header
- Coaching name / page title।
- Language switcher এবং theme toggle।
- Student-এর নাম ও Student ID।

### Welcome area
- Fixed Welcome Message।
- আলাদা Welcome Banner নয়।

### Fee summary cards
তিনটি summary card:
1. **Total Paid** — প্রাসঙ্গিক fee period-এর মোট পরিশোধিত টাকা।
2. **Total Due** — বকেয়া টাকা।
3. **Paid Months** — যে মাসগুলো পুরোপুরি paid হয়েছে, সেসব মাসের সংখ্যা।

Fee summary card-এ ক্লিক করলে `/student/fees`-এ যাবে।

### Student information
- Student Name
- Student ID
- Batch / Class
- Monthly Fee

### Last Payment
- সর্বশেষ payment date
- সর্বশেষ payment amount

### Recent Notices
- সর্বশেষ ৩টি Notice।
- New Notice Badge দেখাতে হবে, তবে Notification Bell থাকবে না।
- Pinned notice থাকলে notice display order-এ pinned-first rule মানতে হবে।
- “View all” link → Notice Board।

### Dashboard rules
- Fee Due থাকলেও আলাদা warning banner থাকবে না।
- Fee Calendar-এ শুধু বর্তমান বছরের ১২ মাস দেখানো হবে।
- Dashboard-এ chart থাকবে না।
- Loading spinner, empty state এবং error state থাকবে।

# 5C. Student Fee Related — `/student/fees`

### Page header
- “Fee Related” title
- Student Name ও Student ID

### Summary
- Total Paid
- Total Due
- Paid Months

### Current-year 12-month Fee Calendar
প্রতি মাসের জন্য status:
- Paid
- Partial
- Due

Color ব্যবহার করবে, কিন্তু শুধু রঙ দিয়ে status বোঝানো যাবে না—text label/icon-ও থাকবে।
শুধু বর্তমান Calendar Year দেখাবে। নতুন বছর শুরু হলে স্বয়ংক্রিয়ভাবে নতুন ১২ মাসের calendar হবে।

### Monthly fee table
Columns:
- Month
- Total Fee
- Paid
- Due
- Status

### Payment history
- Payment Date
- Payment Amount

Student নিজের payment history দেখতে পারবে, কিন্তু edit/delete করতে পারবে না।
কোনো PDF receipt থাকবে না।

### Fee calculation rules
- Batch অনুযায়ী monthly fee নির্ধারিত।
- নতুন Student-এর প্রথম মাসের fee Admin custom করে সেট করতে পারবে।
- পরবর্তী মাসগুলোতে Batch-এর monthly fee প্রযোজ্য হবে।
- Full ও Partial payment support করতে হবে।
- মাসের মোট payment monthly fee-এর সমান বা বেশি হলে status Paid।
- payment 0-এর বেশি কিন্তু monthly fee-এর কম হলে Partial।
- payment 0 হলে Due।
- Overpayment হলে negative due দেখাবে না; overpayment policy implementation-এর আগে স্পষ্টভাবে নির্ধারণ করতে হবে। Default হিসেবে মাসের paid amount-কে fee-এর বেশি দেখানো যাবে, due শূন্য থাকবে; অতিরিক্ত টাকা credit হিসেবে পরের মাসে স্বয়ংক্রিয়ভাবে carry করা যাবে না, যদি না আলাদা সিদ্ধান্ত নেওয়া হয়।
- Admin payment add/edit/delete করলে সংশ্লিষ্ট মাসের status ও totals পুনরায় calculate হবে।

# 5D. Student Notice Board — `/student/notices`

### Notice list
প্রতি Notice card-এ:
- Title
- Description
- Published Date
- Category

Categories:
- Class Update
- Holiday
- Exam
- General

### Ordering and limit
- Pinned Notice থাকলে সবার উপরে।
- বাকি Notice newest-first।
- সর্বশেষ ১০টি Notice-ই database-এ রাখা হবে; নতুন Notice প্রকাশিত হলে ১০টির বাইরে পুরোনো Notice auto-delete হবে।
- Student সর্বশেষ ১০টি Notice দেখতে পারবে।
- Notice attachment (PDF/image), comment, student edit/delete থাকবে না।
- Category filter থাকবে না।
- Notice details modal/page প্রয়োজন হলে একই page-এর detail view হিসেবে করা যাবে; অতিরিক্ত primary navigation item তৈরি করা যাবে না।

# 5E. Student My Profile — `/student/profile`

### Fields
- Student Name
- Student ID (read-only)
- Phone Number
- Batch (read-only)
- Monthly Fee (read-only)

### Permissions
- Student শুধু নিজের Name ও Phone Number edit করতে পারবে।
- Student ID, Batch ও Monthly Fee edit করতে পারবে না।
- Account Status student-এর profile-এ দেখানো হবে না।
- Save button থাকবে; field পরিবর্তন করলেই auto-save হবে না।
- Save-এর আগে validation; save success/error feedback।
- Student অন্য কারও profile দেখতে বা edit করতে পারবে না।

# 5F. Student Change Password — `/student/change-password`

### Fields
- New Password
- Confirm New Password

### Rules
- Old Password চাইবে না—এটাই নির্বাচিত UX requirement।
- New Password minimum ৮ characters।
- Confirm Password match করতে হবে।
- Password change server-side secure auth flow দিয়ে করতে হবে; শুধু frontend validation যথেষ্ট নয়।
- Password কখনো plaintext হিসেবে database-এ রাখা যাবে না।
- সফল হলে confirmation message দেখাবে।
- Security-এর জন্য password change-এর পর current session refresh/re-authentication প্রয়োজন কি না framework-এর secure best practice অনুযায়ী ঠিক করতে হবে।

> Security note: পুরোনো password না চাওয়ার সিদ্ধান্তটি UX requirement; এটি ঝুঁকি বাড়াতে পারে। Supabase-supported secure session verification, recent-auth check বা অন্য server-side protection ব্যবহার করে account takeover ঝুঁকি কমাতে হবে। Antigravity-কে নিরাপত্তা দুর্বল করে শুধু UI-তে password বদলানোর ব্যবস্থা বানাতে দেবে না।

# 5G. Admin Dashboard — `/admin/dashboard`

### Summary cards
- Total Students
- Total Batches
- Total Fee Collected
- Total Due Fee
- Current Month Collection

### Month filter
- Admin নির্দিষ্ট Calendar Month ও Year নির্বাচন করতে পারবে।
- নির্বাচিত মাসের Total Collection ও Total Due দেখাবে।
- Default selection: Current Month।

### Recent Notices
- সর্বশেষ Notice-গুলো দেখাবে।
- Pinned Notice উপরে থাকবে।

### Rules
- Chart থাকবে না।
- Recent Payments section থাকবে না।
- Dashboard-এর Total Students card click করলে Student Management খুলবে না; navigation শুধু sidebar দিয়ে।
- সব amount BDT-তে দেখাবে।
- Dashboard data database থেকে calculate হবে; hardcoded number নয়।

# 5H. Admin Student Management — `/admin/students`

### Main page
- Batch অনুযায়ী আলাদা student list।
- সব Batch-এর Student একসাথে combined list দেখাবে না।
- Batch selector/list থেকে একটি Batch নির্বাচন করলে সেই Batch-এর students দেখাবে।
- Search field: Student ID only।
- Student ID unique হতে হবে।

### Student table columns
- Student Name
- Student ID
- Phone Number
- Batch
- Monthly Fee
- Account Status (Active / Blocked)
- Actions

### Create Student
Fields:
- Student Name
- Student ID (Admin manually enters)
- Phone Number
- Batch
- Initial Password
- First Month Fee (custom value)
- Account Status (default Active)

Rules:
- Duplicate Student ID reject করতে হবে।
- Selected Batch-এর capacity check করতে হবে।
- Batch capacity পূর্ণ হলে Admin-এর capacity বাড়ানোর ব্যবস্থা থাকবে।
- Student account Admin তৈরি করবে; public sign-up নেই।
- Student-কে initial password নিরাপদভাবে দেওয়া হবে; password plaintext log বা database table-এ রাখা যাবে না।

### Edit Student
Admin দেখতে/পরিবর্তন করতে পারবে:
- Student Name
- Phone Number
- Batch (যদি business rules অনুযায়ী move অনুমোদিত হয়; move করলে capacity validate করতে হবে)
- Account Status
- প্রয়োজন হলে প্রথম মাসের custom fee সংশোধনের ব্যবস্থা—payment history বা পরবর্তী মাসের fee অপ্রত্যাশিতভাবে পরিবর্তন না করে।

Student detail/profile view-তে সব তথ্য:
- Name
- Student ID
- Phone
- Batch
- Monthly Fee
- Account Status
- Complete Fee History

### Block / Unblock
- Blocked Student login করতে পারবে না।
- Block করলে data delete হবে না।
- Unblock করলে আবার login করতে পারবে।

### Delete Student
- Permanent delete।
- Confirmation dialog বাধ্যতামূলক।
- সংশ্লিষ্ট profile, fee records এবং payment history delete হবে।
- Database foreign key/cascade behavior স্পষ্টভাবে define করতে হবে।
- ভুল করে delete ঠেকাতে confirmation-এ Student Name ও Student ID দেখাতে হবে।

### Student account security
- Admin Student-এর current password দেখতে পারবে না।
- Admin password reset করতে পারবে।
- Student নিজের profile-এ Account Status দেখতে পারবে না।

# 5I. Admin Batch Management — `/admin/batches`

### Batch list
- সর্বোচ্চ ১০টি Batch।
- Batch Name
- Monthly Fee
- Student Count
- Student Capacity
- Actions

### Create Batch
Fields:
- Batch Name
- Monthly Fee (BDT)
- Student Capacity (default 30)

### Edit Batch
- Batch Name edit
- Monthly Fee edit
- Capacity edit
- Capacity default ৩০; Admin বাড়াতে পারবে।
- Capacity বর্তমান enrolled student count-এর নিচে নামাতে দেওয়া যাবে না।

### Delete Batch
- Confirmation dialog।
- Student যুক্ত থাকলে delete block করবে অথবা আগে Student-দের অন্য Batch-এ move করতে বলবে।
- Batch delete করে Student-এর fee history orphan করা যাবে না।

### Fee behavior
- প্রতিটি Batch-এর আলাদা Monthly Fee।
- নতুন Student-এর first month fee Admin custom করতে পারবে।
- পরবর্তী মাসগুলো Batch monthly fee থেকে আসবে।
- Batch fee পরিবর্তন হলে কোন মাস থেকে কার্যকর হবে তা implementation-এর আগে পরিষ্কার করতে হবে। পুরোনো মাসের fee/payment history পরিবর্তন করা যাবে না। ভবিষ্যৎ মাসের fee calculation snapshot/ledger দিয়ে নিরাপদে পরিচালনা করতে হবে।

# 5J. Admin Fee Management — `/admin/fees`

### View
- Student-wise View only।
- Batch অনুযায়ী student খুঁজে/দেখে Student ID দিয়ে নির্দিষ্ট Student select করা যাবে।
- Student select করলে তার fee details ও payment history দেখাবে।

### Student fee detail
- Student Name
- Student ID
- Batch
- Monthly Fee
- Current Year Fee Calendar
- Month
- Total Fee
- Paid
- Due
- Status
- Payment History

### Add Payment
Fields:
- Month
- Payment Amount

Behavior:
- Payment Date automatically current date/time হবে।
- Payment-এর সঙ্গে Note থাকবে না।
- Full payment ও partial payment support।
- Amount positive হতে হবে।
- Admin payment add করলে monthly Paid/Due/Status পুনরায় calculate হবে।

### Edit Payment
- Admin payment entry edit করতে পারবে।
- Amount পরিবর্তন করা যাবে।
- Payment Date system-recorded থাকবে; প্রয়োজন হলে edit behavior নিরাপদভাবে define করতে হবে, তবে default requirement auto-current date।
- Edit-এর পর totals recalculate হবে।

### Delete Payment
- Admin delete করতে পারবে।
- Confirmation dialog বাধ্যতামূলক।
- Delete-এর পর totals/status recalculate হবে।
- Student payment record edit/delete করতে পারবে না।

### Fee management restrictions
- Bulk fee update নেই।
- Batch-wise বা individual recurring monthly fee change-এর নতুন workflow এখন প্রয়োজন নেই; আগে নির্ধারিত Batch fee ও first-month custom fee নিয়ম অনুসরণ করবে।
- PDF receipt নেই।
- Excel/PDF export নেই।
- Payment note নেই।
- Payment date entry-এর সময় automatically set হবে।

# 5K. Admin Notice Management — `/admin/notices`

### Notice list
- সর্বশেষ ১০টি Notice।
- Pinned-first, তারপর newest-first।
- Title
- Published Date
- Category
- Pin status
- Edit/Delete actions

### Create Notice
Fields:
- Title
- Description
- Category (Class Update / Holiday / Exam / General)

Behavior:
- Publish করলে সঙ্গে সঙ্গে live হবে।
- Published Date automatically set হবে।
- Schedule/publish-later নেই।
- Attachment নেই।
- Category filter নেই।

### Pin / Unpin
- Admin গুরুত্বপূর্ণ Notice pin করতে পারবে।
- Pinned notice Student ও Admin view-তে সবার উপরে থাকবে।
- একাধিক Notice pin করা যাবে কি না—Antigravity-কে simple multi-pin support দিতে বলা যেতে পারে, যদি কোনো ambiguity না থাকে।

### Edit / Delete
- Admin Notice edit ও delete করতে পারবে।
- Delete-এর আগে confirmation।
- নতুন Notice publish করে ১০টির বেশি হলে oldest Notice permanently delete হবে—সর্বশেষ সিদ্ধান্ত অনুযায়ী।

# 5L. Admin My Profile — `/admin/profile`

- Admin-এর নিজের account details দেখাবে।
- Password কখনো show করবে না।
- Admin profile-এ অপ্রয়োজনীয় field বা public contact section থাকবে না।
- Admin account creation/registration নেই।

# 5M. Admin Change Password — `/admin/change-password`

- Admin নিজের password পরিবর্তন করতে পারবে।
- Password minimum ৮ characters।
- Confirm New Password।
- Password plaintext-এ সংরক্ষণ করা যাবে না।
- Admin password recovery email-based।
- Admin-এর current password view করা যাবে না।

# 5N. Admin Backup — `/admin/backup`

### Backup page
- “Download Database Backup” action।
- Admin প্রয়োজনমতো manual backup download করতে পারবে।
- Automatic backup scheduling নেই।
- Backup file-এ sensitive information থাকতে পারে; শুধু Admin permission-এ access।
- Backup export-এ password hash, auth secrets, API keys বা Supabase service-role credentials কখনো অন্তর্ভুক্ত করা যাবে না।
- Free-tier Supabase-এ database dump/export সীমাবদ্ধ হতে পারে। Antigravity-কে নিরাপদ, বাস্তবে কাজ করে এমন backup approach বানাতে বলবে; শুধু fake download button নয়।
- যদি browser-based export করা হয়, authorized server-side function ব্যবহার করতে হবে; client থেকে privileged database credentials ব্যবহার করা যাবে না।
- Backup download সফল না হলে স্পষ্ট error দেখাবে।

---

## 6. Database Design (Suggested)

Antigravity-কে schema তৈরি করতে বলবে এবং migration file project-এ রাখতে বলবে। নিচের schema হলো logical design; Supabase Auth-এর সঙ্গে secureভাবে map করতে হবে।

### 6.1 `profiles`
| Field | Type / Rule | Description |
|---|---|---|
| id | UUID, PK, references auth.users | Auth user ID |
| role | enum: `admin`, `student` | Server-controlled role |
| student_id | text, unique, nullable for admin | Student login ID |
| full_name | text | Name |
| phone | text | Phone |
| batch_id | UUID, nullable | Student batch |
| is_blocked | boolean, default false | Student account status |
| preferred_language | text | `bn` / `en` |
| theme | text | `light` / `dark` |
| created_at | timestamptz | Created time |
| updated_at | timestamptz | Updated time |

### 6.2 `batches`
| Field | Type / Rule | Description |
|---|---|---|
| id | UUID, PK | Batch ID |
| name | text, unique | Batch name |
| monthly_fee | numeric/integer | Monthly fee in BDT |
| capacity | integer, default 30 | Initial capacity |
| created_at | timestamptz | Created time |
| updated_at | timestamptz | Updated time |

Constraint: total batch count সর্বোচ্চ ১০—server-side transaction/RPC দিয়ে enforce করতে হবে, শুধু frontend count check নয়।

### 6.3 `student_monthly_fees`
প্রতি Student ও Calendar Month-এর fee snapshot/record।
| Field | Type / Rule | Description |
|---|---|---|
| id | UUID, PK | Record ID |
| student_id | UUID, FK profiles.id | Student |
| fee_month | date বা month-start date | Calendar month |
| total_fee | numeric/integer | ওই মাসের নির্ধারিত fee |
| created_at | timestamptz | Created time |

Unique constraint: `(student_id, fee_month)`।

এই table দিয়ে পুরোনো মাসের fee amount সংরক্ষিত থাকবে; ভবিষ্যতে Batch fee বদলালেও আগের মাসের record বদলাবে না।

### 6.4 `payments`
| Field | Type / Rule | Description |
|---|---|---|
| id | UUID, PK | Payment ID |
| student_monthly_fee_id | UUID, FK | কোন মাসের payment |
| amount | numeric/integer, positive | Payment amount |
| paid_at | timestamptz | Automatically set current time |
| created_by | UUID, FK profiles.id | Admin who recorded payment |
| created_at | timestamptz | Created time |
| updated_at | timestamptz | Updated time |

Payment note field থাকবে না।

### 6.5 `notices`
| Field | Type / Rule | Description |
|---|---|---|
| id | UUID, PK | Notice ID |
| title | text | Notice title |
| description | text | Notice body |
| category | enum/text | Class Update / Holiday / Exam / General |
| is_pinned | boolean | Pin status |
| published_at | timestamptz | Publish time |
| created_by | UUID, FK profiles.id | Admin |
| created_at | timestamptz | Created time |
| updated_at | timestamptz | Updated time |

Notice publish করার পর ১০টির বেশি হলে oldest notice delete করতে হবে—transaction/RPC বা safe server-side operation দিয়ে।

### 6.6 Optional `app_settings`
- `fixed_welcome_message_bn`
- `fixed_welcome_message_en`
- `coaching_name`
- প্রয়োজনীয় global configuration।

Fixed welcome message Admin edit করতে পারবে না। Coaching name deployment/setup configuration থেকে আসতে পারে।

### 6.7 Derived values
নিচের value সম্ভব হলে database query/view/RPC দিয়ে derive করতে হবে:
- Total Paid
- Total Due
- Paid Months
- Monthly Paid Amount
- Monthly Due
- Monthly Status
- Total Fee Collected
- Current Month Collection

একই business logic একাধিক জায়গায় আলাদা করে লিখে inconsistent calculation তৈরি করা যাবে না।

---

## 7. Fee Rules — Must Be Consistent

1. Fee calendar year January–December।
2. প্রতিটি Student-এর প্রতি মাসের জন্য একটি monthly fee record থাকবে।
3. Batch-এর monthly fee default source।
4. Student-এর first month fee Admin custom করতে পারবে।
5. Payment একাধিকবার add করা যাবে; partial payment support।
6. Monthly paid = ঐ মাসের সব payment-এর sum।
7. Due = max(total fee − paid, 0)।
8. Status:
   - `Paid` — paid >= total fee
   - `Partial` — paid > 0 এবং paid < total fee
   - `Due` — paid = 0
9. Paid Months = সম্পূর্ণ Paid মাসের সংখ্যা।
10. Payment delete/edit করলে সব derived values recalculate হবে।
11. পুরোনো মাসের fee snapshot পরিবর্তন করা যাবে না।
12. Payment date system automatically set করবে।
13. Payment note, PDF receipt, bulk update, Excel/PDF export থাকবে না।
14. Overpayment carry-forward automatic হবে না; due zero থাকবে। Admin-কে overpayment clearly দেখাতে হবে অথবা amount validation দিয়ে monthly due-এর বেশি payment আটকাতে হবে—Antigravity implementation-এর আগে এই policy-তে নিরাপদ default প্রস্তাব করবে।

---

## 8. Security, Privacy & Access Control

### 8.1 Supabase Auth
- Password authentication Supabase Auth দিয়ে।
- Student ID login identifier securely map করতে হবে।
- Admin account একটিই।
- Student self-registration বন্ধ।
- Password reset student-এর জন্য বন্ধ; Admin reset করবে।
- Admin recovery email-based।
- Password plaintext কখনো database-এ নয়।

### 8.2 Role-based access
- Admin সব management data access করতে পারবে।
- Student শুধু নিজের profile, own fee records, own payments এবং published notices দেখতে পারবে।
- Student অন্য Student-এর ID দিয়ে data query করতে পারবে না।
- Student কোনো payment add/edit/delete করতে পারবে না।
- Student কোনো notice create/edit/delete করতে পারবে না।
- Student batch fee বা account status change করতে পারবে না।
- Admin-only operation server-side enforce করতে হবে।

### 8.3 Row Level Security
প্রতিটি private table-এ RLS enable করতে হবে।
- `profiles`: Student নিজের profile read করতে পারবে; শুধু allowed fields update করতে পারবে। Admin manage করতে পারবে।
- `batches`: authenticated Student প্রয়োজনীয় batch information read করতে পারবে; write Admin only।
- `student_monthly_fees`: Student শুধু নিজের records read; Admin manage।
- `payments`: Student শুধু নিজের payment records read; Admin manage।
- `notices`: authenticated users latest published notices read; Admin create/edit/delete/pin।
- Admin role যাচাই trusted database claim/secure server-side profile lookup দিয়ে করতে হবে; user-editable metadata বিশ্বাস করা যাবে না।

### 8.4 Session
- ১ ঘণ্টা inactivity হলে session expire/force sign-out।
- Browser close হলে session তাৎক্ষণিক expire নাও হতে পারে; secure cookie/session behavior framework অনুযায়ী configure করতে হবে।
- Session expiry হলে login page-এ redirect।
- Admin ও Student—উভয়ের জন্য একই inactivity rule।

### 8.5 Data safety
- Destructive actions confirmation।
- Database constraints।
- Input validation server-side।
- SQL injection/XSS/CSRF protections framework best practices অনুযায়ী।
- Secret keys client bundle-এ নয়।
- Sensitive details error message-এ প্রকাশ নয়।
- Production logs-এ password বা secret লেখা যাবে না।

---

## 9. Functional Acceptance Checklist

Development complete বলার আগে Antigravity-কে নিচের সব test করতে বলবে।

### Authentication
- [ ] Admin login works।
- [ ] Student ID + password login works।
- [ ] Public registration নেই।
- [ ] Blocked Student login করতে পারে না।
- [ ] Student Admin route access করতে পারে না।
- [ ] Logged-out user private route access করতে পারে না।
- [ ] ১ ঘণ্টা inactivity timeout কাজ করে।
- [ ] Password minimum ৮ characters।
- [ ] Admin password recovery email flow works।
- [ ] Student password reset নিজে করতে পারে না।

### Student
- [ ] Student Dashboard শুধু নিজের data দেখায়।
- [ ] Fee summary correct।
- [ ] Current-year ১২ মাসের calendar correct।
- [ ] Paid/Partial/Due status correct।
- [ ] Payment history read-only।
- [ ] Latest ৩টি notice dashboard-এ।
- [ ] Notice Board-এ latest ১০টি notice।
- [ ] Student নিজের name ও phone edit করে Save করতে পারে।
- [ ] Student অন্যের profile/fee দেখতে পারে না।
- [ ] Student Batch ও Monthly Fee read-only দেখতে পারে।

### Admin
- [ ] Admin Dashboard totals database থেকে আসে।
- [ ] Month selector collection/due update করে।
- [ ] সর্বোচ্চ ১০টি Batch।
- [ ] Batch capacity default ৩০; Admin বাড়াতে পারে।
- [ ] Student ID duplicate reject হয়।
- [ ] Student create/edit/block/unblock/delete works।
- [ ] Student profile-এ complete information দেখা যায়।
- [ ] Admin password দেখতে পারে না; reset করতে পারে।
- [ ] Fee Management student-wise।
- [ ] Add/edit/delete payment works।
- [ ] Payment date automatic।
- [ ] Payment changes fee status recalculate করে।
- [ ] Notice create/edit/delete/pin works।
- [ ] Notice count ১০-এর বেশি হলে oldest delete হয়।
- [ ] Manual backup সত্যিকার download দেয় অথবা unsupported হলে clear explanation দেয়।

### UI / Accessibility
- [ ] Mobile/tablet/desktop responsive।
- [ ] Light/Dark theme works and preference persists।
- [ ] বাংলা/English switch works and preference persists।
- [ ] Keyboard navigation and visible focus।
- [ ] Form validation ও error states।
- [ ] Loading spinner।
- [ ] Empty states।
- [ ] Destructive confirmation dialogs।
- [ ] কোনো broken link/button নেই।
- [ ] কোনো fake/demo data production-এ নেই।

---

## 10. Antigravity-তে কাজ করার পদ্ধতি

একবারে “পুরো website বানাও” বললে Antigravity অসম্পূর্ণ বা inconsistent code তৈরি করতে পারে। তাই নিচের prompt-গুলো **একটি করে** দেবে। প্রতিটি ধাপ শেষে app run করে test করবে, তারপর পরের prompt দেবে।

### শুরু করার আগে
1. Antigravity-তে নতুন project/workspace খুলো।
2. উপরের এই MD file project context-এ রাখো বা প্রথম prompt-এ এর contents reference করো।
3. Project-এর Coaching name, Admin recovery email এবং deployment credentials নিজেরা পরে configure করবে।
4. কোনো real Student data বা real password prompt/chat-এ paste করবে না।
5. সব credential `.env.local` বা Supabase secure configuration-এ রাখবে; Git-এ commit করবে না।

---

## 11. Copy-Paste Prompts for Antigravity

> **ব্যবহার:** প্রতিটি prompt আলাদা করে Antigravity-তে paste করবে। কোনো ধাপের কাজ যাচাই না করে পরের ধাপে যাবে না। Antigravity যেন existing working code অকারণে rewrite না করে।

### Prompt 1 — Project Planning & Architecture

```text
I want to build a private Coaching Management Website. Read the complete project specification in the provided Markdown file carefully before coding.

Your first task is NOT to build the whole application. First:
1. Summarize the requirements.
2. Propose a complete architecture using Next.js App Router, TypeScript, Tailwind CSS and Supabase.
3. Propose the route structure, reusable components and database schema.
4. Explain the authentication design for Admin and Students.
5. Explain the Row Level Security (RLS) policy design.
6. Identify requirement conflicts, security risks, and any decisions that need clarification.
7. Create a phased implementation plan with test checkpoints.

Important constraints:
- Use free-tier-compatible services only.
- Do not enable paid services or incur charges.
- Do not invent the coaching name; use YOUR_COACHING_NAME as a placeholder.
- Do not create public student registration.
- There is exactly one predefined Admin account.
- Student login UI uses Student ID + Password.
- Student and Admin have separate protected dashboards.
- Never expose Supabase service-role keys in client code.
- Never store plaintext passwords.
- Do not start coding until you present the architecture and identify unresolved decisions.

Keep the complete project specification as the source of truth. If any requirement is ambiguous, ask me instead of silently inventing a behavior.
```

### Prompt 2 — Initialize the Project

```text
Implement Phase 1 only: initialize the project.

Requirements:
- Next.js App Router
- TypeScript
- Tailwind CSS
- Clean reusable component structure
- ESLint and formatting
- Responsive layout foundation
- Environment variable validation
- .env.example with placeholders only
- README with setup instructions

Create a clean folder structure for:
- app routes
- components
- lib
- services
- types
- hooks
- styles
- Supabase migrations

Do not add fake authentication or fake production data.
Do not put secrets in source code.
Do not implement all pages yet.

After implementation:
1. Run the project.
2. Run lint and TypeScript checks.
3. Fix all errors.
4. Tell me exactly how to start the development server.
```

### Prompt 3 — Supabase Database & RLS

```text
Implement Phase 2: Supabase database schema and security.

Use the approved architecture and project specification.

Create version-controlled SQL migration files for:
- profiles
- batches
- student_monthly_fees
- payments
- notices
- app settings if needed

Requirements:
- UUID primary keys where appropriate.
- Unique Student ID.
- Maximum 10 batches enforced securely on the server/database, not only in the UI.
- Default batch capacity 30; Admin can increase it.
- One monthly fee record per student per calendar month.
- Payment amount must be positive.
- Payment date defaults to current timestamp.
- No payment note column.
- Notice categories: Class Update, Holiday, Exam, General.
- Notice pin support.
- Preserve historical monthly fee snapshots.
- Add useful indexes and foreign keys.
- Define safe deletion behavior.

Enable RLS on every private table.
Write policies so:
- Admin can manage all coaching data.
- Student can read only their own profile, monthly fee records and payment history.
- Student cannot write payment records or notices.
- Authenticated users can read published notices.
- Only Admin can create, edit, delete or pin notices.
- Student cannot change their own role, Student ID, batch, monthly fee or blocked status.

Do not trust client-supplied role values.
Do not expose service-role keys.
Add SQL comments explaining security-sensitive policies.

After creating migrations, review every policy for privilege escalation and explain how to apply the migrations.
```

### Prompt 4 — Authentication & Protected Routes

```text
Implement Phase 3: secure authentication and route protection.

Build one shared login page for Admin and Students.
Login fields:
- Student ID
- Password

The login UI must not ask the user to choose Admin or Student.
Determine role securely from trusted server-side data.

Requirements:
- Exactly one predefined Admin account.
- No public registration.
- Admin creates Student accounts.
- Student ID must be unique.
- Securely map Student ID to Supabase Auth without showing an email field to Students.
- Blocked Students must not be allowed to log in.
- Admin login redirects to /admin/dashboard.
- Student login redirects to /student/dashboard.
- Students cannot access /admin routes.
- Logged-out visitors cannot access protected routes.
- Admin password recovery uses the configured recovery email.
- Students cannot self-reset passwords.
- Never show or store plaintext passwords.
- Use secure cookies/session handling.
- Implement one-hour inactivity timeout for both roles.
- Browser closing alone must not be treated as guaranteed immediate server-side logout.

Create secure server-side helpers for current user, role checks and ownership checks.
Test direct URL access, not only sidebar navigation.
Do not proceed to all dashboard pages until authentication is verified.
```

### Prompt 5 — Design System, Sidebar & Shared Layout

```text
Implement Phase 4: shared UI design system and layouts.

Visual style:
- Minimal & Elegant
- Sage Green primary accent
- Off-white background
- Light Gray secondary surfaces
- Soft White cards
- Soft charcoal dark theme
- Muted green dark-theme accent

Requirements:
- Responsive desktop fixed left sidebar.
- Tablet compact/collapsible sidebar.
- Mobile navigation drawer.
- Separate Admin and Student sidebar menus exactly as specified.
- No separate Logout item/button in either sidebar.
- Coaching name only; no logo.
- Bengali and English language switcher.
- Light and Dark theme toggle.
- Persist theme and language preferences.
- Minimal spinner.
- Accessible buttons, inputs, tables and dialogs.
- Consistent spacing, typography, borders and card styles.
- No footer copyright.
- No support/contact section.
- No separate Welcome Banner.

Create reusable components for:
- App shell
- Sidebar
- Header
- Theme toggle
- Language switcher
- Summary card
- Data table
- Status badge
- Form field
- Confirmation dialog
- Toast/feedback
- Loading and empty states

Do not use placeholder navigation links that appear functional but do nothing.
```

### Prompt 6 — Student Pages

```text
Implement Phase 5: all Student pages using real Supabase data and the approved RLS rules.

Pages:
- /student/dashboard
- /student/fees
- /student/notices
- /student/profile
- /student/change-password

Dashboard:
- Student name and Student ID
- Batch and monthly fee
- Total Paid, Total Due, Paid Months cards
- Last payment date and amount
- Fixed welcome message
- Latest 3 notices
- New Notice badge, no notification bell
- Clicking fee summary opens Fee Related
- No chart and no separate due warning

Fee Related:
- Current calendar year's 12 months only
- Paid, Partial and Due status
- Monthly table: Month, Total Fee, Paid, Due, Status
- Full payment history with date and amount
- Read-only for Student
- No PDF receipt

Notice Board:
- Latest 10 notices only
- Pinned first, then newest first
- Title, description, published date and category
- No category filter, attachments, comments or student editing

My Profile:
- Show name, Student ID, phone, batch and monthly fee
- Student can edit only name and phone
- Student ID, batch and monthly fee read-only
- Account status must not be shown
- Save button required

Change Password:
- New Password and Confirm New Password
- Minimum 8 characters
- No old-password field in the UI
- Use a secure server-side/auth flow; do not weaken security just to satisfy the UI requirement

Every page must have loading, empty, error and success states.
Never use hardcoded sample data as if it were real.
Test that Student A cannot access Student B's data.
```

### Prompt 7 — Admin Dashboard & Student Management

```text
Implement Phase 6: Admin Dashboard and Student Management.

Admin Dashboard:
- Total Students
- Total Batches
- Total Fee Collected
- Total Due Fee
- Current Month Collection
- Month/year selector to view selected month's collection and due
- Recent Notices
- No charts
- No Recent Payments section
- Clicking Total Students must not navigate to Student Management

Student Management:
- Students displayed in separate Batch lists; no combined all-batches list
- Search by Student ID only
- Create, edit, block, unblock and permanently delete Student
- Admin manually enters unique Student ID
- Fields: name, Student ID, phone, batch, initial password, first-month custom fee
- Admin can view complete student profile and fee history
- Admin can change phone number
- Admin can reset password but cannot view current password
- Blocked Student cannot log in; data remains
- Permanent deletion requires a confirmation dialog showing Student Name and Student ID
- Student self-registration remains disabled

Validate batch capacity before assigning a Student.
Use secure server-side actions and database constraints.
Test all CRUD operations and role permissions.
```

### Prompt 8 — Batch Management

```text
Implement Phase 7: Admin Batch Management.

Requirements:
- Maximum 10 batches.
- Each batch has a name, monthly fee, student count and capacity.
- Default capacity is 30.
- Admin can increase capacity above 30.
- Admin can create, edit and delete batches.
- Prevent capacity from being reduced below current enrolled student count.
- Prevent deleting a batch while students are assigned; require moving students first.
- Batch monthly fee applies to future monthly fee records.
- Historical fee snapshots must never change when a batch fee changes.
- First month fee for a new Student can be set manually by Admin.
- Show clear validation and confirmation messages.

Enforce the 10-batch limit in secure server/database logic, not only frontend validation.
Test boundary cases: 10 batches, 11th batch, 30 students, 31st student, capacity increase and capacity decrease.
```

### Prompt 9 — Fee Management

```text
Implement Phase 8: Admin Fee Management.

The selected view is Student-wise only.

Workflow:
1. Admin chooses a Batch.
2. Admin searches/selects a Student using Student ID.
3. Show the Student's fee calendar, monthly fee details and full payment history.

Show:
- Student name, Student ID, Batch, Monthly Fee
- Current-year 12-month calendar
- Month, Total Fee, Paid, Due, Status
- Payment history

Payment actions:
- Add payment
- Edit payment
- Delete payment

Rules:
- Full and partial payments supported.
- Payment date automatically uses current date/time.
- Payment note is not included.
- Payment amount must be positive.
- Delete requires confirmation.
- Recalculate Paid, Due and Status after every add/edit/delete.
- Student cannot add/edit/delete payments.
- No bulk fee update.
- No PDF receipt.
- No Excel/PDF export.
- No payment note.

Use database transactions or safe server-side operations to avoid inconsistent totals.
Test full payment, partial payment, zero payment, multiple payments, edit, delete and overpayment behavior.
Do not silently invent an overpayment carry-forward rule.
```

### Prompt 10 — Notice Management

```text
Implement Phase 9: Admin Notice Management.

Notice fields:
- Title
- Description
- Published Date (automatic)
- Category: Class Update, Holiday, Exam, General
- Pin status

Requirements:
- Admin can create, edit, delete, pin and unpin notices.
- Publishing makes the notice visible immediately.
- No scheduled publishing.
- No PDF/image attachment.
- No comments.
- No category filter.
- Pinned notices appear first.
- Other notices sorted newest first.
- Keep only the latest 10 notices.
- When a new notice makes the count exceed 10, permanently delete the oldest notice.
- Student Dashboard shows latest 3.
- Student Notice Board shows latest 10.
- Student cannot modify notices.

Make the 10-notice retention operation safe and atomic if possible.
Add confirmation before deletion.
Test pin ordering and automatic removal of the oldest notice.
```

### Prompt 11 — Profile, Password & Backup

```text
Implement Phase 10: Admin Profile, Admin Change Password and Manual Backup.

Admin Profile:
- Show Admin's own account details.
- Never show the current password.
- No Admin registration.

Admin Change Password:
- New password and confirm password.
- Minimum 8 characters.
- Use secure Supabase Auth flow.
- Admin password recovery uses the configured recovery email.

Backup:
- Admin-only page.
- Manual Download Database Backup action.
- No automatic backup schedule.
- Never include passwords, password hashes, auth secrets, API keys or service-role credentials in a downloadable backup.
- Use a real secure server-side export/backup approach supported by the selected free-tier services.
- Do not create a fake download button.
- If full database backup is not possible on the free tier, explain the limitation and implement the safest feasible export of permitted application data.
- Show success/error feedback.

Test that Student accounts cannot access the backup route or trigger the backup action.
```

### Prompt 12 — Final QA, Security Review & Deployment

```text
Implement Phase 11: final testing, security review and deployment preparation.

Do not add new features that are not in the project specification.

Run:
- TypeScript checks
- ESLint
- Production build
- Responsive UI checks
- Authentication tests
- RLS/security tests
- Student ownership tests
- Admin-only action tests
- Fee calculation tests
- Batch capacity tests
- Notice retention tests
- Backup permission tests

Inspect for:
- Exposed secrets
- Service-role key in client bundle
- Insecure direct database access
- Missing RLS
- Client-trusted role values
- Student access to other students' records
- Broken route protection
- Fake buttons
- Hardcoded production data
- Incorrect BDT calculations
- Incorrect Bangladesh timezone display
- Broken mobile layout
- Inaccessible controls

Fix all issues before deployment.

Prepare:
1. README setup guide.
2. Supabase project setup instructions.
3. Environment variable checklist.
4. Admin account secure bootstrap instructions.
5. Database migration instructions.
6. Free-tier deployment guide.
7. Post-deployment smoke-test checklist.

Never commit .env.local or secrets.
Do not activate paid plans or paid services without asking me first.
```

---

## 12. Deployment Setup Checklist

### Supabase
- [ ] Supabase account/project তৈরি।
- [ ] Database migrations apply।
- [ ] RLS enabled and tested।
- [ ] Authentication configuration।
- [ ] Admin recovery email configure।
- [ ] One Admin account securely bootstrap।
- [ ] Student ID login mapping test।
- [ ] Environment variables collect।

### Local project
- [ ] `.env.local` তৈরি।
- [ ] Supabase URL এবং anon/publishable key configure।
- [ ] Service-role key কেবল server environment-এ; সম্ভব হলে প্রয়োজন না হলে ব্যবহার নয়।
- [ ] `npm install`।
- [ ] `npm run dev`।
- [ ] `npm run lint`।
- [ ] `npm run build`।

### Hosting
- [ ] Git repository create।
- [ ] Secrets host-এর environment settings-এ add।
- [ ] Vercel বা নির্বাচিত free host-এ deploy।
- [ ] Free subdomain test।
- [ ] Login ও protected routes test।
- [ ] Mobile test।
- [ ] Production database access/RLS test।
- [ ] Free-tier limits monitor।

### Before real students use it
- [ ] Test Admin account works।
- [ ] At least one test Student works।
- [ ] Student cannot see another student's information।
- [ ] Payment calculations verified manually।
- [ ] Backup procedure tested।
- [ ] Recovery email works।
- [ ] Coaching name set correctly।
- [ ] Real student data only after security review।

---

## 13. Project-wide Master Instruction for Antigravity

প্রতিটি নতুন Antigravity task-এর শুরুতে প্রয়োজন হলে এই instruction paste করবে:

```text
Treat the Coaching Management Website Markdown specification as the single source of truth.

Work in small, verifiable phases. Before editing, inspect the existing project and understand its current structure. Preserve working features and avoid unnecessary rewrites.

Do not:
- invent new features,
- use fake data as production data,
- create public student registration,
- add a second Admin account,
- expose secrets,
- store plaintext passwords,
- trust client-side role checks,
- bypass Supabase RLS,
- create buttons that do not work,
- use paid services without asking,
- silently change the approved business rules.

For every task:
1. State the files you plan to change.
2. Implement only the requested phase.
3. Run lint, type checks and relevant tests.
4. Fix errors before finishing.
5. Summarize what changed.
6. Tell me how to test it manually.
7. List any remaining issue or limitation honestly.

If requirements conflict or are unclear, ask one concise question before implementing the ambiguous behavior.
```

---

## 14. Decisions to Confirm During Implementation

নিচের বিষয়গুলো আগের আলোচনায় পুরোপুরি নির্দিষ্ট হয়নি। Antigravity যেন নিজে থেকে ঝুঁকিপূর্ণ সিদ্ধান্ত না নেয়—প্রয়োজনে তোমার কাছে জিজ্ঞেস করবে।

1. **Coaching-এর সঠিক নাম** — `YOUR_COACHING_NAME` বদলাতে হবে।
2. **Admin recovery email** — deployment-এর সময় configure করতে হবে।
3. **Admin initial password** — secure bootstrap দিয়ে set করতে হবে; chat বা source code-এ লিখবে না।
4. **Student ID authentication mapping** — Supabase Auth-এ নিরাপদভাবে Student ID login কীভাবে map হবে তা architecture review করতে হবে।
5. **Batch fee পরিবর্তনের কার্যকর সময়** — পুরোনো মাসের fee অপরিবর্তিত রেখে নতুন fee কোন মাস থেকে প্রযোজ্য হবে।
6. **Overpayment** — মাসিক fee-এর বেশি payment গ্রহণ করা হবে কি না; automatic carry-forward হবে না।
7. **Payment edit-এর date** — payment amount edit করলে original payment date অপরিবর্তিত থাকবে কি না।
8. **Manual backup-এর free-tier বাস্তবতা** — Supabase/hosting-এর বর্তমান free-tier-এ কোন backup/export পদ্ধতি সমর্থিত।
9. **Student move between batches** — Batch পরিবর্তন করলে কোন মাস থেকে নতুন Batch fee কার্যকর হবে।

---

## 15. Final Build Order

| Order | Phase | Expected result |
|---:|---|---|
| 1 | Requirements & Architecture | Approved technical plan |
| 2 | Project Initialization | Next.js app runs |
| 3 | Database & RLS | Secure schema |
| 4 | Authentication | Admin/Student login works |
| 5 | Design System & Layout | Responsive shell |
| 6 | Student Pages | Student portal |
| 7 | Admin Dashboard & Students | Student management |
| 8 | Batch Management | Batch CRUD and capacity |
| 9 | Fee Management | Payment and fee ledger |
| 10 | Notice Management | Notice CRUD and pin |
| 11 | Profile, Password, Backup | Account and backup tools |
| 12 | QA & Deployment | Tested live website |

**সবচেয়ে গুরুত্বপূর্ণ:** Antigravity-কে এক prompt-এ পুরো website বানাতে বলবে না। Prompt 1 থেকে শুরু করে প্রতিটি phase test ও approve করে তারপর পরের phase-এ যাবে। Free plan-এর usage limit থাকলে কাজ ছোট ছোট task-এ ভাগ করে progress Git-এ commit করবে।
