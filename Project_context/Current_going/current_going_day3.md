# hiSwara — Day 3 Guide (Daily Vocabulary)

**Date:** December 2, 2026
**Deadline:** December 5, 2026
**Goal Today:** User sees today's English word with Marathi meaning, example sentence, can mark it as learned.

---

## Day 2 Done ✅

- Register API working
- Login API working
- JWT auth working
- Welcome → Register → Login → Home flow working

---

## What We Build Today

```
Home Screen → Vocabulary Screen
                    ↓
           GET /vocabulary/today   ← protected route (needs JWT)
                    ↓
           Shows word card:
           - English word
           - Marathi meaning
           - Example sentence
           - Pronunciation hint
           - Mark as Learned button
                    ↓
           POST /vocabulary/learned  ← saves to user_vocabulary table
```

---

## Big Picture: How Backend + Frontend Talk

```
Frontend (React Native / Expo)
      │
      │  HTTP Request (fetch)
      │  Headers: { Authorization: "Bearer <JWT>" }
      │
      ▼
Backend (Express + Node.js)
      │
      ├── middleware/auth.ts   ← checks JWT, adds userId to request
      ├── routes/vocabulary.ts ← defines URLs
      └── controllers/vocabularyController.ts ← business logic + DB query
                    │
                    ▼
             PostgreSQL (pg pool)
                    │
           vocabulary table + user_vocabulary table
```

**Who calls what:**
- User taps "Daily Word" on Home → `VocabularyScreen` mounts → `fetchTodayWord()` runs
- `fetchTodayWord()` sends `GET /vocabulary/today` with JWT header
- Express receives → `authenticate` middleware checks JWT → `getTodayWord` controller queries DB
- DB returns word row → controller sends JSON → frontend sets state → screen re-renders with word

---

## Folder Structure After Today

```
backend/src/
├── routes/
│   ├── auth.ts              ✅ done
│   └── vocabulary.ts        ← NEW
├── controllers/
│   ├── authController.ts    ✅ done
│   └── vocabularyController.ts  ← NEW
├── middleware/
│   └── auth.ts              ✅ done
├── db/
│   └── index.ts             ✅ done
└── index.ts                 ← update: add vocabulary routes

frontend/screens/
├── WelcomeScreen.tsx        ✅ done
├── RegisterScreen.tsx       ✅ done
├── LoginScreen.tsx          ✅ done
├── HomeScreen.tsx           ✅ done (update: add vocabulary button)
└── VocabularyScreen.tsx     ← NEW
```

---

## CONCEPT: Separation of Concerns (Routes vs Controllers)

Before writing any code, understand this pattern — it's the same as Laravel.

| Layer | Node.js (Express) | Laravel equivalent |
|-------|-------------------|--------------------|
| Route file | `routes/vocabulary.ts` | `routes/api.php` |
| Controller | `controllers/vocabularyController.ts` | `app/Http/Controllers/VocabularyController.php` |
| Middleware | `middleware/auth.ts` | `app/Http/Middleware/Authenticate.php` |
| DB query | `pool.query(...)` | `DB::table()->get()` or Eloquent |

Route file just says: "URL X → goes to function Y in controller Z".
Controller does the actual work: validate, query DB, return response.
Middleware sits in between: checks conditions before the controller runs.

---

## Step 1 — Create Database Tables

### CONCEPT: Many-to-Many Relationship

The same relationship you know from Laravel — like `users` and `roles` with a pivot table `role_user`.

Here:
- `vocabulary` → one word per day, shared across all users
- `user_vocabulary` → junction/pivot table — tracks WHICH user learned WHICH word

```
users           user_vocabulary       vocabulary
─────           ───────────────       ──────────
id  ←────────── user_id               id
name            vocabulary_id ──────► id
email           learned_at            word
                                      marathi_meaning
                                      date
```

**Laravel analogy:**
```php
// Laravel pivot table
$user->words()->attach($vocabulary_id);  // mark as learned
$user->words()->get();                   // get history
```
In Node.js we write the SQL manually — no ORM magic — but the concept is identical.

Open pgAdmin → Query Tool → run this:

```sql
-- Vocabulary table: stores daily words
-- One row = one word = one day
CREATE TABLE vocabulary (
  id SERIAL PRIMARY KEY,
  word VARCHAR(100) NOT NULL,
  marathi_meaning VARCHAR(255) NOT NULL,
  example_sentence TEXT NOT NULL,
  pronunciation_hint VARCHAR(255),
  date DATE UNIQUE NOT NULL,     -- UNIQUE: only one word per day, globally
  created_at TIMESTAMP DEFAULT NOW()
);

-- User vocabulary table: tracks which words each user learned
-- This is the junction/pivot table (many-to-many)
CREATE TABLE user_vocabulary (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  vocabulary_id INTEGER REFERENCES vocabulary(id) ON DELETE CASCADE,
  learned_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(user_id, vocabulary_id)   -- same user can't mark same word twice
);
```

**Why two tables:**
- `vocabulary` — the word itself, shared for all users
- `user_vocabulary` — tracks which user learned which word (many-to-many)

**Why `UNIQUE(user_id, vocabulary_id)`:**
Prevents user from marking same word as learned twice. DB throws error if duplicate — we handle it in controller with `ON CONFLICT DO NOTHING`.

**Why `ON DELETE CASCADE`:**
If a user is deleted → their learned-word records auto-delete too. If a vocabulary word is deleted → the learned records for that word auto-delete. No orphan rows.

**PostgreSQL vs MySQL syntax here:**
```sql
-- MySQL uses:
UNIQUE KEY unique_user_word (user_id, vocabulary_id),
FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE

-- PostgreSQL uses (cleaner):
UNIQUE(user_id, vocabulary_id)
user_id INTEGER REFERENCES users(id) ON DELETE CASCADE
```

Verify tables created:
```sql
SELECT table_name FROM information_schema.tables WHERE table_schema = 'public';
```

---

## Step 2 — Seed Vocabulary Data

### CONCEPT: Database Seeding

In Laravel: `php artisan db:seed` runs `DatabaseSeeder.php` which calls individual seeder classes.
In Node.js / PostgreSQL: no built-in seeder command — we just run INSERT SQL directly in pgAdmin.

Seeding = inserting known test/initial data into the DB so your feature works without an admin panel.

MVP 1 = manual seed. MVP 2 = LLM generates words dynamically.

Still in pgAdmin, run this to insert words for the next 5 days:

```sql
-- NOTE: single quotes ONLY in PostgreSQL — double quotes = column/table name reference
INSERT INTO vocabulary (word, marathi_meaning, example_sentence, pronunciation_hint, date) VALUES
('Confidence',    'आत्मविश्वास', 'Speak with confidence in every situation.',         'kon-fi-dens',         '2026-12-02'),
('Opportunity',   'संधी',        'Every day brings a new opportunity to learn.',      'op-or-too-ni-tee',    '2026-12-03'),
('Dedication',    'समर्पण',      'Success comes with dedication and hard work.',      'ded-i-kay-shun',      '2026-12-04'),
('Achievement',   'यश',          'Your achievement inspires everyone around you.',    'a-cheev-ment',        '2026-12-05'),
('Communication', 'संवाद',       'Good communication is the key to success.',         'ko-myoo-ni-kay-shun', '2026-12-06');
```

**Why pre-seeded:**
LLM integration comes in MVP 2. For now we seed manually so the feature works end-to-end.

Verify data:
```sql
SELECT * FROM vocabulary ORDER BY date;
```

**Check today's word specifically:**
```sql
-- MySQL uses: WHERE date = CURDATE()
-- PostgreSQL uses:
SELECT * FROM vocabulary WHERE date = CURRENT_DATE;
```

---

## Step 3 — Create Vocabulary Route

### CONCEPT: Express Router

`Router()` from Express is exactly like Laravel's route group.

```php
// Laravel (routes/api.php)
Route::middleware('auth:sanctum')->group(function () {
    Route::get('/vocabulary/today', [VocabularyController::class, 'getTodayWord']);
    Route::post('/vocabulary/learned', [VocabularyController::class, 'markLearned']);
});
```

```typescript
// Node.js (routes/vocabulary.ts) — same idea
router.get('/today', authenticate, getTodayWord);
router.post('/learned', authenticate, markLearned);
```

**How `router.get('/today', authenticate, getTodayWord)` works step by step:**
1. User hits `GET /vocabulary/today`
2. Express calls `authenticate` middleware first
3. If JWT is valid → `authenticate` calls `next()` → Express calls `getTodayWord`
4. If JWT is invalid → `authenticate` sends 401 → `getTodayWord` never runs

This is called **middleware chaining** — you can pass multiple functions and Express runs them left to right.

Create file `backend/src/routes/vocabulary.ts`:

```typescript
import { Router } from 'express';
// Named imports from controller — each function is a separate export
import { getTodayWord, markLearned, getHistory } from '../controllers/vocabularyController';
// authenticate = our custom JWT middleware from Day 2
import { authenticate } from '../middleware/auth';

const router = Router();

// All vocabulary routes are protected — user must be logged in
// Pattern: router.METHOD('path', middleware, controllerFunction)
router.get('/today', authenticate, getTodayWord);
router.post('/learned', authenticate, markLearned);
router.get('/history', authenticate, getHistory);

export default router;
```

**Why `authenticate` on every route:**
Vocabulary is personal — we need to know which user is requesting to track their progress. No anonymous access.

**TypeScript note:** `Router` is a TypeScript type imported from express. In plain JS:
```javascript
// JS
const { Router } = require('express');
// TS
import { Router } from 'express';  // same thing, ES module syntax
```

---

## Step 4 — Create Vocabulary Controller

### CONCEPT: `AuthRequest` — TypeScript Interface Extension

Remember from Day 2 middleware: we created `AuthRequest` which extends Express's `Request` to carry `userId` and `userEmail`.

```typescript
// In middleware/auth.ts (already done Day 2):
export interface AuthRequest extends Request {
  userId?: number;
  userEmail?: string;
}
```

**Why extend Request?**
Express's default `Request` type has no `userId` field. After `authenticate` middleware verifies the JWT and sets `req.userId = decoded.userId`, TypeScript would complain "Property 'userId' does not exist on type 'Request'". 

So we tell TypeScript: "I have a custom Request that also has userId on it" — that's `AuthRequest`.

**Laravel analogy:**
```php
// Laravel just gives you $request->user() built in
// Node has no such luxury — we extend the type manually
$request->user()->id  // Laravel built-in

req.userId  // our custom AuthRequest field
```

---

### CONCEPT: `async/await` in Node.js

Laravel controllers run synchronously by default — PHP waits for the DB query to finish before moving to the next line.

Node.js is async by default — everything that talks to I/O (DB, file, network) is non-blocking. `async/await` is the syntax to write async code that LOOKS synchronous.

```typescript
// Without async/await (callback hell — old Node.js way)
pool.query('SELECT...', (err, result) => {
  if (err) { ... }
  pool.query('SELECT...', (err2, result2) => {  // nested callbacks
    // hell
  });
});

// With async/await (modern — what we use)
const result = await pool.query('SELECT...');
const result2 = await pool.query('SELECT...');
// reads top to bottom, like PHP
```

`async` before a function means it returns a Promise.
`await` inside pauses execution until the Promise resolves.

---

### CONCEPT: Parameterized Queries `$1, $2`

**Security: SQL Injection prevention**

```typescript
// DANGEROUS — string concatenation (SQL injection possible)
pool.query(`SELECT * FROM vocabulary WHERE date = '${today}'`);

// SAFE — parameterized query (pg library escapes it)
pool.query('SELECT * FROM vocabulary WHERE date = $1', [today]);
```

`$1` is PostgreSQL's placeholder. The second argument `[today]` is the values array. `pg` library replaces `$1` with the actual value safely.

**Laravel equivalent:**
```php
DB::select('SELECT * FROM vocabulary WHERE date = ?', [$today]);
// or
DB::table('vocabulary')->where('date', $today)->get();
```

---

### CONCEPT: Spread Operator `...` in JavaScript/TypeScript

The spread operator `...` copies all properties of an object into a new object.

```typescript
const word = { id: 1, word: 'Confidence', date: '2026-12-02' };
const extra = { ...word, already_learned: false };
// extra = { id: 1, word: 'Confidence', date: '2026-12-02', already_learned: false }
```

**Why use it in the response:**
The DB returns the `vocabulary` row. We want to ADD `already_learned` to it without touching the original. So `{ ...word, already_learned: ... }` creates a new object = word's fields + our extra field.

There's no direct Laravel equivalent (PHP uses `array_merge()` for arrays).

---

Create file `backend/src/controllers/vocabularyController.ts`:

```typescript
import { Response } from 'express';
import pool from '../db';
// AuthRequest is our custom type (extends Request + has userId)
import { AuthRequest } from '../middleware/auth';

// ─────────────────────────────────────────────
// GET /vocabulary/today
// Who calls this: frontend VocabularyScreen on mount
// What it does: finds today's word, checks if user already learned it
// Returns: vocabulary row + already_learned boolean
// ─────────────────────────────────────────────
export const getTodayWord = async (req: AuthRequest, res: Response) => {
  try {
    // new Date().toISOString() = "2026-12-02T00:00:00.000Z"
    // .split('T')[0]           = "2026-12-02"  ← matches DATE column format
    const today = new Date().toISOString().split('T')[0];
    console.log('Fetching vocabulary for date:', today);

    // $1 = today (parameterized — safe from SQL injection)
    const result = await pool.query(
      'SELECT * FROM vocabulary WHERE date = $1',
      [today]
    );

    // result.rows = array of matching rows (like Laravel's ->get() returns Collection)
    // result.rows[0] = first row (like ->first())
    if (result.rows.length === 0) {
      res.status(404).json({ message: 'No vocabulary word for today' });
      return;  // stop function — don't send another response below
    }

    const word = result.rows[0];

    // Check if this user already learned today's word
    // req.userId was set by authenticate middleware (from JWT payload)
    const learnedResult = await pool.query(
      'SELECT id FROM user_vocabulary WHERE user_id = $1 AND vocabulary_id = $2',
      [req.userId, word.id]
    );

    // Spread operator: copies all word fields + adds already_learned key
    res.json({
      ...word,
      already_learned: learnedResult.rows.length > 0,
    });
  } catch (err) {
    console.error('getTodayWord error:', err);
    res.status(500).json({ message: 'Server error' });
  }
};

// ─────────────────────────────────────────────
// POST /vocabulary/learned
// Who calls this: frontend when user taps "Mark as Learned"
// What it does: inserts into user_vocabulary (ignores if already exists)
// Body: { vocabulary_id: number }
// ─────────────────────────────────────────────
export const markLearned = async (req: AuthRequest, res: Response) => {
  // Destructuring from req.body — like $request->input('vocabulary_id') in Laravel
  const { vocabulary_id } = req.body;

  if (!vocabulary_id) {
    res.status(400).json({ message: 'vocabulary_id is required' });
    return;
  }

  try {
    // Safety check: does the word actually exist?
    const wordExists = await pool.query(
      'SELECT id FROM vocabulary WHERE id = $1',
      [vocabulary_id]
    );

    if (wordExists.rows.length === 0) {
      res.status(404).json({ message: 'Word not found' });
      return;
    }

    // ON CONFLICT DO NOTHING = if UNIQUE(user_id, vocabulary_id) already exists, skip silently
    // MySQL equivalent: INSERT IGNORE INTO ... or ON DUPLICATE KEY UPDATE learned_at = learned_at
    // No error thrown — cleaner than checking first then inserting
    await pool.query(
      `INSERT INTO user_vocabulary (user_id, vocabulary_id)
       VALUES ($1, $2)
       ON CONFLICT (user_id, vocabulary_id) DO NOTHING`,
      [req.userId, vocabulary_id]
    );

    res.json({ message: 'Marked as learned', vocabulary_id });
  } catch (err) {
    console.error('markLearned error:', err);
    res.status(500).json({ message: 'Server error' });
  }
};

// ─────────────────────────────────────────────
// GET /vocabulary/history
// Who calls this: future History screen (not built yet)
// What it does: returns all words this user has marked as learned
// ─────────────────────────────────────────────
export const getHistory = async (req: AuthRequest, res: Response) => {
  try {
    // JOIN query: vocabulary + user_vocabulary (like Laravel's ->join())
    // WHERE uv.user_id = $1 → only this user's history
    const result = await pool.query(
      `SELECT v.*, uv.learned_at
       FROM vocabulary v
       JOIN user_vocabulary uv ON v.id = uv.vocabulary_id
       WHERE uv.user_id = $1
       ORDER BY uv.learned_at DESC`,
      [req.userId]
    );

    // result.rows = array of joined rows
    res.json({ words: result.rows });
  } catch (err) {
    console.error('getHistory error:', err);
    res.status(500).json({ message: 'Server error' });
  }
};
```

**Why `ON CONFLICT DO NOTHING`:**
Instead of checking then inserting (two queries), we let PostgreSQL handle duplicates in one query. Cleaner and faster.

**Why `toISOString().split('T')[0]`:**
Gets today's date as `"2026-12-02"` format which matches the `DATE` column in PostgreSQL.

**Why `return` after sending a response:**
Without `return`, Node.js continues running the function and may try to send a second response — which causes "Cannot set headers after they are sent" error. Always `return` after `res.json()` or `res.status().json()`.

---

## Step 5 — Update `backend/src/index.ts`

### CONCEPT: Module Registration in Express

Just like Laravel's `RouteServiceProvider` where you register route files:

```php
// Laravel — RouteServiceProvider.php
Route::prefix('api')->group(base_path('routes/api.php'));
```

In Express we do it in `index.ts`:
```typescript
app.use('/vocabulary', vocabularyRoutes);
// All routes inside vocabularyRoutes get prefixed with /vocabulary
// So router.get('/today') becomes GET /vocabulary/today
```

Add vocabulary routes. Your full `index.ts` should look like this:

```typescript
import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import pool from "./db";
import authRoutes from "./routes/auth";
import vocabularyRoutes from "./routes/vocabulary";   // ← NEW import

dotenv.config();

const app = express();
const PORT = process.env.PORT || 5000;

// Global middleware — applies to every request
app.use(cors());           // allows cross-origin requests (frontend on 8081, backend on 5000)
app.use(express.json());   // parses JSON body → available as req.body

// Routes — prefix + route file
// /auth  → routes in auth.ts      (e.g. /auth/register, /auth/login)
// /vocabulary → routes in vocabulary.ts
app.use('/auth', authRoutes);
app.use('/vocabulary', vocabularyRoutes);   // ← NEW

// Health check
app.get("/health", async (req, res) => {
  try {
    await pool.query("SELECT 1");
    res.json({
      status: "hiSwara is running smoothly",
      database: "connected..!",
    });
  } catch (err) {
    res.status(500).json({
      status: "hiSwara running",
      database: "not connected..!",
    });
  }
});

app.listen(PORT, () => {
  console.log(`hiSwara backend is running on http://localhost:${PORT}`);
});
```

**What changes from before:** Only two lines — `import vocabularyRoutes` and `app.use('/vocabulary', vocabularyRoutes)`. Everything else stays the same.

---

## Step 6 — Test with Postman

### CONCEPT: Why Test Backend Before Frontend

Always test backend APIs independently before wiring frontend. If something breaks in the app, you'll know immediately whether it's the backend logic or the frontend code. Postman = your backend debugger.

**First — Login to get token:**
- POST `http://localhost:5000/auth/login`
- Body (raw → JSON):
```json
{
  "email": "kishor@test.com",
  "password": "test1234"
}
```
- Copy the `token` from response

**Then — Get today's word (protected):**
- GET `http://localhost:5000/vocabulary/today`
- Headers tab → Add:
  - Key: `Authorization`
  - Value: `Bearer YOUR_TOKEN_HERE`
- Hit Send

Expected response:
```json
{
  "id": 1,
  "word": "Confidence",
  "marathi_meaning": "आत्मविश्वास",
  "example_sentence": "Speak with confidence in every situation.",
  "pronunciation_hint": "kon-fi-dens",
  "date": "2026-12-02",
  "already_learned": false
}
```

**What "Bearer" means:**
`Bearer` is the token type in the HTTP Authorization header. The standard format is `Bearer <token>`. Our middleware checks `authHeader.startsWith('Bearer ')` to validate this format.

**Mark as learned:**
- POST `http://localhost:5000/vocabulary/learned`
- Headers: `Authorization: Bearer YOUR_TOKEN`
- Body:
```json
{
  "vocabulary_id": 1
}
```

Expected:
```json
{
  "message": "Marked as learned",
  "vocabulary_id": 1
}
```

**Get history:**
- GET `http://localhost:5000/vocabulary/history`
- Headers: `Authorization: Bearer YOUR_TOKEN`

**Without the Authorization header you will get:**
```json
{ "message": "No token provided" }
```
That's the middleware working correctly — protecting the route.

**Backend done ✅ — move to frontend**

---

## Step 7 — Frontend: Vocabulary Screen

### CONCEPT: React Hooks

Hooks are functions that let you use React features (state, lifecycle) inside functional components.

Before hooks (React < 16.8) you needed class components. Now: functions + hooks = same power.

The two hooks we use in this screen:

**1. `useState` — Component Memory**

```typescript
// TypeScript
const [word, setWord] = useState<any>(null);
//     ^^^^  ^^^^^^^^               ^^^
//     value  setter fn            initial value
//
// TypeScript generic <any> tells TS: this state can hold any type
// In plain JS: const [word, setWord] = useState(null);  — no <any> needed
```

Every time you call `setWord(newValue)`, React re-renders the component with the new value.
Think of it like a reactive `$word` variable in Vue, or a Livewire property in Laravel.

```typescript
const [loading, setLoading] = useState(true);   // starts as true (spinner visible)
const [marking, setMarking] = useState(false);  // starts as false (button not disabled)
```

**2. `useEffect` — Run Code After Render**

```typescript
useEffect(() => {
  fetchTodayWord();   // run this once after the component mounts
}, []);               // [] = empty dependency array = run only once (on mount)
```

`useEffect` with `[]` = runs once when the component first appears on screen.
Like `componentDidMount()` in old React class components.
Like `mounted()` in Vue.
Like Laravel's `boot()` on a model.

**Why we can't make `useEffect` itself async:**
```typescript
// WRONG — useEffect callback cannot be async directly
useEffect(async () => {
  await fetchTodayWord();  // React doesn't like this
}, []);

// CORRECT — define async function inside, then call it
useEffect(() => {
  fetchTodayWord();   // fetchTodayWord is async — this is fine
}, []);
```

---

### CONCEPT: `fetch()` API

`fetch()` is built into the browser and React Native. It's the equivalent of:
- Laravel's `Http::get()` (Laravel HTTP Client)
- PHP's `curl`
- JavaScript's `axios.get()`

```typescript
const res = await fetch('http://localhost:5000/vocabulary/today', {
  headers: { Authorization: `Bearer ${token}` },
});
```

`fetch()` returns a Response object. We call `await res.json()` to parse the JSON body.
`res.ok` is `true` if status code is 200-299.

---

### CONCEPT: Template Literals (Backtick Strings)

```typescript
// JavaScript/TypeScript template literal
`Bearer ${token}`

// PHP equivalent
"Bearer {$token}"

// Old JS string concatenation
'Bearer ' + token
```

Template literals use backticks `` ` `` and `${}` for variables. Cleaner than concatenation.

---

### CONCEPT: Spread Operator in State Update

```typescript
// Don't mutate state directly — React won't detect the change
word.already_learned = true;   // WRONG

// Create a NEW object with the updated field
setWord({ ...word, already_learned: true });   // CORRECT
```

`{ ...word, already_learned: true }` = copy all fields from `word` into a new object, then override/add `already_learned: true`.

---

### CONCEPT: React Native Components vs HTML

| React Native | HTML equivalent | What it does |
|-------------|-----------------|--------------|
| `<View>` | `<div>` | Container box |
| `<Text>` | `<p>` or `<span>` | Text display |
| `<ScrollView>` | `<div style="overflow:auto">` | Scrollable container |
| `<TouchableOpacity>` | `<button>` | Pressable with opacity effect |
| `<TextInput>` | `<input>` | Text field |
| `<ActivityIndicator>` | CSS spinner | Loading spinner |
| `StyleSheet.create({})` | CSS | Styles (but no pixels, uses dp units) |
| `Alert.alert('msg')` | `alert('msg')` | Native dialog popup |

---

Create file `frontend/screens/VocabularyScreen.tsx`:

```typescript
// React hooks — useState for state management, useEffect for side effects
import { useEffect, useState } from 'react';
import {
  View,               // like <div>
  Text,               // like <p>
  StyleSheet,         // CSS alternative for React Native
  TouchableOpacity,   // pressable button
  ActivityIndicator,  // loading spinner
  Alert,              // native popup dialog
  ScrollView,         // scrollable container (browser scrolls auto, RN needs this explicitly)
} from 'react-native';
// Our storage helper from Day 2 — reads JWT from AsyncStorage
import { getToken } from '../utils/storage';

// navigation prop: injected by React Navigation — has .navigate(), .goBack(), etc.
// `: any` = TypeScript type annotation — tells TS this prop can be any type
export default function VocabularyScreen({ navigation }: any) {
  // useState: component memory — React re-renders when any of these change
  const [word, setWord] = useState<any>(null);        // the vocabulary object from API
  const [loading, setLoading] = useState(true);        // true while fetching
  const [marking, setMarking] = useState(false);       // true while marking learned

  // useEffect with [] — runs ONCE when component first mounts (like componentDidMount)
  useEffect(() => {
    fetchTodayWord();
  }, []);

  // async function — talks to backend API
  const fetchTodayWord = async () => {
    try {
      const token = await getToken();   // read JWT from AsyncStorage
      // fetch = built-in HTTP client
      const res = await fetch('http://localhost:5000/vocabulary/today', {
        // Authorization header = how we send JWT to backend
        // Template literal: `Bearer ${token}` = "Bearer eyJhbGc..."
        headers: { Authorization: `Bearer ${token}` },
      });

      const data = await res.json();   // parse JSON response body

      if (!res.ok) {   // res.ok = true if status 200-299
        Alert.alert('Error', data.message || 'Failed to load word');
        return;
      }

      setWord(data);   // triggers re-render with vocabulary data
    } catch (err) {
      Alert.alert('Error', 'Could not connect to server');
    } finally {
      setLoading(false);   // always runs — hides spinner whether success or error
    }
  };

  const handleMarkLearned = async () => {
    if (!word || word.already_learned) return;   // guard: skip if already learned

    setMarking(true);   // disables button + shows spinner on button
    try {
      const token = await getToken();
      const res = await fetch('http://localhost:5000/vocabulary/learned', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${token}`,
          'Content-Type': 'application/json',   // tells server body is JSON
        },
        // JSON.stringify: converts JS object to JSON string for HTTP body
        body: JSON.stringify({ vocabulary_id: word.id }),
      });

      const data = await res.json();

      if (!res.ok) {
        Alert.alert('Error', data.message || 'Failed to mark as learned');
        return;
      }

      // Spread operator: copies all word fields + overrides already_learned
      // This is immutable update — creates new object, doesn't mutate old one
      // React needs new object reference to detect state change and re-render
      setWord({ ...word, already_learned: true });
    } catch (err) {
      Alert.alert('Error', 'Could not connect to server');
    } finally {
      setMarking(false);
    }
  };

  // ── Conditional Rendering ──
  // React renders based on state — different JSX for different states

  // State 1: still loading → show spinner
  if (loading) {
    return (
      <View style={styles.centered}>
        <ActivityIndicator size="large" color="#4F46E5" />
      </View>
    );
  }

  // State 2: loaded but no word found → show message
  if (!word) {
    return (
      <View style={styles.centered}>
        <Text style={styles.noWord}>No word available for today</Text>
        <TouchableOpacity onPress={() => navigation.goBack()}>
          <Text style={styles.back}>← Go Back</Text>
        </TouchableOpacity>
      </View>
    );
  }

  // State 3: word loaded → show card
  return (
    // ScrollView: needed in RN to make content scrollable (browser does this auto)
    // contentContainerStyle: applies padding/style to inner content area
    <ScrollView style={styles.container} contentContainerStyle={styles.content}>
      <TouchableOpacity onPress={() => navigation.goBack()} style={styles.backBtn}>
        <Text style={styles.backText}>← Home</Text>
      </TouchableOpacity>

      <Text style={styles.label}>Word of the Day</Text>

      <View style={styles.card}>
        {/* word.word = "Confidence" — accessing object property */}
        <Text style={styles.word}>{word.word}</Text>
        <Text style={styles.pronunciation}>🔊 {word.pronunciation_hint}</Text>

        <View style={styles.divider} />

        <Text style={styles.sectionLabel}>Marathi Meaning</Text>
        <Text style={styles.marathi}>{word.marathi_meaning}</Text>

        <View style={styles.divider} />

        <Text style={styles.sectionLabel}>Example Sentence</Text>
        <Text style={styles.example}>"{word.example_sentence}"</Text>
      </View>

      {/* Dynamic style: applies learnedBtn (green) if already_learned is true */}
      {/* Array syntax [style1, condition && style2] — merges styles */}
      <TouchableOpacity
        style={[
          styles.learnBtn,
          word.already_learned && styles.learnedBtn,   // adds green style if learned
        ]}
        onPress={handleMarkLearned}
        disabled={word.already_learned || marking}     // disables if learned or loading
      >
        {/* Conditional rendering inside JSX using ternary operator */}
        {marking ? (
          <ActivityIndicator color="#fff" />
        ) : (
          <Text style={styles.learnBtnText}>
            {word.already_learned ? '✅ Learned!' : 'Mark as Learned'}
          </Text>
        )}
      </TouchableOpacity>
    </ScrollView>
  );
}

// StyleSheet.create = React Native's CSS
// Values are numbers (density-independent pixels) not "px" strings
// No classes, no inheritance — each component styles itself
const styles = StyleSheet.create({
  container: {
    flex: 1,               // flex: 1 = fill all available space (like CSS flex-grow: 1)
    backgroundColor: '#fff',
  },
  content: {
    padding: 24,
    paddingTop: 60,        // extra top padding for status bar
  },
  centered: {
    flex: 1,
    justifyContent: 'center',   // vertical center (main axis in column layout)
    alignItems: 'center',       // horizontal center (cross axis)
    backgroundColor: '#fff',
  },
  backBtn: {
    marginBottom: 24,
  },
  backText: {
    color: '#4F46E5',
    fontSize: 15,
  },
  label: {
    fontSize: 13,
    color: '#888',
    textTransform: 'uppercase',
    letterSpacing: 1,
    marginBottom: 16,
  },
  card: {
    backgroundColor: '#F5F5FF',
    borderRadius: 20,
    padding: 28,
    marginBottom: 24,
  },
  word: {
    fontSize: 36,
    fontWeight: 'bold',
    color: '#4F46E5',
    marginBottom: 8,
  },
  pronunciation: {
    fontSize: 14,
    color: '#888',
    marginBottom: 20,
  },
  divider: {
    height: 1,
    backgroundColor: '#e0e0f0',
    marginVertical: 16,
  },
  sectionLabel: {
    fontSize: 12,
    color: '#aaa',
    textTransform: 'uppercase',
    letterSpacing: 1,
    marginBottom: 8,
  },
  marathi: {
    fontSize: 24,
    color: '#1a1a1a',
    fontWeight: '600',
  },
  example: {
    fontSize: 15,
    color: '#444',
    lineHeight: 24,
    fontStyle: 'italic',
  },
  learnBtn: {
    backgroundColor: '#4F46E5',
    padding: 16,
    borderRadius: 12,
    alignItems: 'center',
  },
  learnedBtn: {
    backgroundColor: '#16a34a',   // green — overrides purple when learned
  },
  learnBtnText: {
    color: '#fff',
    fontSize: 16,
    fontWeight: '600',
  },
  noWord: {
    fontSize: 16,
    color: '#888',
    marginBottom: 16,
  },
  back: {
    color: '#4F46E5',
    fontSize: 15,
  },
});
```

---

## Step 8 — Update HomeScreen

### CONCEPT: `navigation.navigate('Vocabulary')`

React Navigation works like a router in Laravel/web. Each screen is a "route".

```typescript
// Web / Laravel equivalent
window.location.href = '/vocabulary';     // URL change
<Link to="/vocabulary" />                 // React Router

// React Navigation
navigation.navigate('Vocabulary');        // go to Vocabulary screen
navigation.goBack();                      // go back (like browser back button)
navigation.reset({ routes: [{ name: 'Home' }] });  // clear history + go to screen
```

`navigation` is a prop injected by React Navigation into every screen component that is registered in the Stack.Navigator.

Add vocabulary button to `frontend/screens/HomeScreen.tsx`.

Find the Daily Word card and update it. Change this `<View>` to `<TouchableOpacity>`:

```typescript
// Before (plain View — not clickable):
<View style={styles.card}>
  <Text style={styles.cardEmoji}>📖</Text>
  <Text style={styles.cardTitle}>Daily Word</Text>
  <Text style={styles.cardSub}>Coming Day 3</Text>
</View>

// After (TouchableOpacity — clickable, navigates to Vocabulary):
<TouchableOpacity
  style={styles.card}
  onPress={() => navigation.navigate('Vocabulary')}
>
  <Text style={styles.cardEmoji}>📖</Text>
  <Text style={styles.cardTitle}>Daily Word</Text>
  <Text style={styles.cardSub}>Tap to learn</Text>
</TouchableOpacity>
```

**What changed:** `<View>` → `<TouchableOpacity>` + added `onPress` handler + updated subtitle text.

**Why arrow function in `onPress`:**
```typescript
onPress={navigation.navigate('Vocabulary')}    // WRONG — calls it immediately on render
onPress={() => navigation.navigate('Vocabulary')}  // CORRECT — calls it only when pressed
```
`onPress` expects a function reference, not a function call result. The arrow function `() =>` wraps it.

---

## Step 9 — Update App.tsx Navigation

### CONCEPT: React Navigation Stack Navigator

The Stack Navigator is like a URL router but for screens. It maintains a "stack" — you push screens on and pop them off.

```typescript
// Web Router (React Router)
<Routes>
  <Route path="/home" element={<HomeScreen />} />
  <Route path="/vocabulary" element={<VocabularyScreen />} />
</Routes>

// React Navigation Stack
<Stack.Navigator>
  <Stack.Screen name="Home" component={HomeScreen} />
  <Stack.Screen name="Vocabulary" component={VocabularyScreen} />
</Stack.Navigator>
```

Each `Stack.Screen` = one route. The `name` is what you pass to `navigation.navigate('Vocabulary')`.

Add `VocabularyScreen` to the navigator in `frontend/App.tsx`:

```typescript
// Add this import at the top with other screen imports
import VocabularyScreen from './screens/VocabularyScreen';
```

Full updated navigator section:

```typescript
<Stack.Navigator
  initialRouteName={initialRoute}
  screenOptions={{ headerShown: false }}   // hide top nav bar on all screens
>
  <Stack.Screen name="Welcome" component={WelcomeScreen} />
  <Stack.Screen name="Register" component={RegisterScreen} />
  <Stack.Screen name="Login" component={LoginScreen} />
  <Stack.Screen name="Home" component={HomeScreen} />
  <Stack.Screen name="Vocabulary" component={VocabularyScreen} />  {/* ← NEW */}
</Stack.Navigator>
```

**What changes:** Just one new `<Stack.Screen>` line + one import at the top. Nothing else changes.

---

## Step 10 — Run and Test Full Flow

**Terminal 1 — Backend:**
```bash
cd backend
npm run dev
```

**Terminal 2 — Frontend:**
```bash
cd frontend
npx expo start --web
```

**Test flow:**
1. Login → Home screen
2. Tap "Daily Word" card
3. Word of the day shows with Marathi meaning
4. Tap "Mark as Learned"
5. Button turns green → "✅ Learned!"
6. Go back → go back to Vocabulary → `already_learned: true` persists

**Why `already_learned` persists:**
When you go back and return to VocabularyScreen, `useEffect` runs again → `fetchTodayWord()` fires → backend checks `user_vocabulary` table → returns `already_learned: true` from DB → button shows green.

The state isn't saved in memory — it's re-fetched from the database every time the screen mounts. That's the correct pattern.

---

## Potential Bugs & Fixes

| Bug | Cause | Fix |
|-----|-------|-----|
| `No vocabulary word for today` | Date not matching seed data | Check today's date vs seed dates. Add today's date to seed. |
| `401 Unauthorized` on vocabulary routes | Token not sent | Add `Authorization: Bearer <token>` header in every request |
| `Cannot read property of undefined` on frontend | word is null before fetch completes | Loading state handles this — check `if (loading)` branch |
| `duplicate key value violates unique constraint` | Marking same word twice | Handled with `ON CONFLICT DO NOTHING` — no issue |
| `relation user_vocabulary does not exist` | Table not created | Run CREATE TABLE again in pgAdmin |
| Token expired | JWT expired after 7 days | Login again to get new token |
| `vocabulary_id is required` from Postman | Forgot body in POST | Add body `{ "vocabulary_id": 1 }` |
| `Cannot set headers after they are sent` | Forgot `return` after `res.json()` | Add `return` before every `res.status().json()` call |
| Screen shows stale data after marking learned | State not updated locally | Use `setWord({ ...word, already_learned: true })` after success |

---

## Quick Debug Checklist

If something breaks, check in this order:

1. Is backend running? → `http://localhost:5000/health`
2. Is token valid? → Try login again, copy fresh token
3. Is date matching? → Run `SELECT * FROM vocabulary` in pgAdmin
4. Is the table created? → Run `SELECT table_name FROM information_schema.tables WHERE table_schema = 'public';` in pgAdmin
5. Check terminal logs → `console.log` tells you exactly where it stopped
6. Check Postman → test the API directly before testing from app

---

## TypeScript vs JavaScript — Summary of Differences Used Today

| Concept | JavaScript | TypeScript |
|---------|------------|------------|
| State declaration | `useState(null)` | `useState<any>(null)` |
| Function param | `function foo({ navigation })` | `function foo({ navigation }: any)` |
| Interface | — not available — | `interface AuthRequest extends Request {}` |
| Type assertion | — not available — | `decoded as { userId: number; email: string }` |
| Import | `const { Router } = require('express')` | `import { Router } from 'express'` |
| Export | `module.exports = router` | `export default router` |

TypeScript adds type safety at development time — it catches errors before you run the code. JavaScript only catches them at runtime (when it crashes).

---

## Node.js Concepts Summary (What You Used Today)

| Concept | What it does | Laravel analogy |
|---------|-------------|-----------------|
| `async/await` | Handles async operations like sync code | PHP default is sync |
| `pool.query()` | Runs SQL query, returns Promise | `DB::select()` |
| `result.rows` | Array of DB rows | `->get()` collection |
| `result.rows[0]` | First row | `->first()` |
| `req.body` | POST body data | `$request->input()` |
| `req.headers` | HTTP headers | `$request->header()` |
| `res.json()` | Send JSON response | `response()->json()` |
| `res.status(404).json()` | Send status + JSON | `response()->json(..., 404)` |
| `next()` | Pass to next middleware | `return $next($request)` |
| `export default` | Export one thing from file | `return class` / no equivalent |
| `export const` | Export named function | `public function` |

---

## Day 3 Checklist

- [ ] Step 1  — Create `vocabulary` and `user_vocabulary` tables in PostgreSQL
- [ ] Step 2  — Seed vocabulary data (5 words for 5 days)
- [ ] Step 3  — Create `src/routes/vocabulary.ts`
- [ ] Step 4  — Create `src/controllers/vocabularyController.ts`
- [ ] Step 5  — Update `src/index.ts` to include vocabulary routes
- [ ] Step 6  — Test all 3 endpoints in Postman with JWT token
- [ ] Step 7  — Create `screens/VocabularyScreen.tsx`
- [ ] Step 8  — Update `HomeScreen.tsx` — Daily Word card navigates to vocabulary
- [ ] Step 9  — Update `App.tsx` — add Vocabulary to navigator
- [ ] Step 10 — Full flow test: Login → Home → Daily Word → Mark Learned

---

## Day 4 Preview (Dec 3)

- Create `translations` table
- `POST /translate` → Marathi ↔ English using LLM or static for now
- Translator screen with text input + language toggle
- "Practice this sentence" button linking to AI chat
