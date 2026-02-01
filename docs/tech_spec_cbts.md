# **Technical Specification: Minimalist CBT System (Flutter \+ Supabase)**

## **1\. System Overview and Stack**

| Component | Technology | Role |
| :---- | :---- | :---- |
| **Frontend (Mobile & Web)** | **Flutter (Dart)** | Cross-platform UI/UX, Business Logic, State Management. |
| **Backend / DB** | **Supabase** | PostgreSQL Database, Authentication (Auth), Realtime, Row Level Security (RLS), PostgREST API, Postgres Functions. |
| **Design Standard** | **Minimalist** | Clean lines, ample whitespace, high legibility. |
| **Core Theme** | **Blue** | Primary color, associated with trust, stability, and intelligence. |

---

## **2\. Flutter Design Specification (Minimalist Blue Theme)**

The UI/UX must adhere to a clean, modern, and minimalist aesthetic for high focus and low cognitive load, especially during exams.

### **2.1. Color Palette**

| Usage | Color Name | Hex Code (Example) | Role in Design |
| :---- | :---- | :---- | :---- |
| **Primary** | **Primary Blue** (e.g., Deep Sky Blue) | \#0077B6 | Headers, primary buttons, active states, important icons. |
| **Secondary** | **Accent Yellow/Orange** | \#FFB703 | Call-to-action (CTA) buttons, warnings/timers (e.g., exam time left), progress indicators. Provides necessary contrast. |
| **Background** | **Light Gray / White** | \#F8F9FA / \#FFFFFF | Main backgrounds, cards, and containers. Maximize whitespace for minimal feel. |
| **Text/Icons** | **Navy / Dark Gray** | \#023047 | Body text, navigation labels, inactive icons. Ensure high contrast ratio against light background. |
| **Success/Error** | **Material Green/Red** | \#4CAF50 / \#F44336 | Dedicated colors for system feedback. |

### **2.2. Typography and Layout**

* **Font:** Use a clean, highly readable font (e.g., **Roboto** or a similar Material font).  
* **Spacing:** Implement **consistent vertical and horizontal padding** (e.g., multiples of 8 or 16 pixels). Use ample empty space (whitespace) to frame content.  
* **Containers:** Use **Card** widgets with minimal elevation and rounded corners (small radius, e.g., 8.0) for grouping related content (e.g., exam details, question boxes).  
* **Minimalism Principle:** Avoid drop shadows, gradients (unless subtle), and excessive ornamentation. Focus is on content.

### **2.3. Platform-Specific UI Components**

| Role | Access Platform | Key Flutter Widgets/Technique |
| :---- | :---- | :---- |
| **Siswa (Student)** | **Mobile App** | **Paging View/Carousel:** For navigating between questions. **Bottom Navigation Bar:** For main sections (Exams, Results, Profile). **Floating Action Button (FAB):** For submitting/reviewing the exam. |
| **Admin/Guru (Web)** | **Web App (Dashboard)** | **$DataTable$ / $PaginatedDataTable$:** For user, class, and result management. **Side Navigation Rail:** For dashboard navigation. **Responsive Layout:** Must adapt well to desktop/tablet views. |

---

## **3\. Flutter Functional Requirements**

### **3.1. General (All Roles)**

* **Authentication Flow:** Implement $Auth$ state listener to redirect users based on successful login and $role$ check (Supabase $Auth$ \+ $users$ table).  
* **Error Handling:** Use a clean, non-intrusive method for displaying errors (e.g., **Snackbars** or **Toast messages**).

### **3.2. Student App: Exam Flow (Mobile)**

* **Exam List:** Display active/scheduled exams (Blue theme for active status). Each item shows $title$ and remaining time before start.  
* **Question Interface:**  
  * **Minimalist Question Card:** Clear separation of question text and options.  
  * **Timer Display:** Prominently placed, visible, and color-coded (e.g., **Primary Blue**; switches to **Accent Yellow/Orange** when time is low).  
  * **Answer Submission:** **$supabase.from('student\\\_answers').upsert()$** must be implemented to save answers periodically and on navigation/submission.  
* **Security (CBT):** Use the $AppLifecycleListener$ or $WidgetsBindingObserver$ to detect when the app is minimized or backgrounded. Trigger a Supabase Function call upon detection.

### **3.3. Teacher/Admin Dashboard: Data Management (Web)**

* **Data Grids:** All $CRUD$ operations (Users, Questions, Exams) must use responsive data tables with filtering and sorting capabilities.  
* **Question Input:** Design a **clean, structured form** for manual $QUESTION$ and $OPTION$ creation, including rich text editing capabilities if required.  
* **Real-time Monitoring:** Use **Supabase Realtime** to display an auto-updating list/grid of students currently active in an exam, showing their $online$ status and time remaining.

---

## **4\. Supabase Backend Requirements**

### **4.1. Row Level Security (RLS)**

| Role | Table | RLS Policy |
| :---- | :---- | :---- |
| **Siswa** | $student\\\_answers$, $student\\\_results$ | $SELECT$ dan $INSERT/UPDATE$ hanya untuk $user\\\_id$ mereka sendiri. |
| **Guru** | $questions$, $options$ | $CRUD$ hanya diizinkan jika $class\\\_id$ terkait dengan $user\\\_id$ Guru ($teacher\\\_courses$). |
| **Admin** | $users$, $settings$ | $CRUD$ diizinkan untuk semua data jika $user\\\_role \= 'Admin'$. |

### **4.2. Database Logic (Postgres Functions)**

* **FN\_CALCULATE\_SCORE:** A Postgres Function triggered on exam end time to calculate PG scores (by checking $student\\\_answers$ against $options.is\\\_correct$) and populate $student\\\_results$.  
* **FN\_INTERVENE\_EXAM:** A function callable by the Admin role to force $UPDATE$ the $exams.end\\\_time$ or $status$ globally.

