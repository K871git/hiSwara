# hiSwara — Day 4 Guide (Translator)

**Date:** December 3, 2026
**Deadline:** December 5, 2026
**Goal Today:** User can type a Marathi phrase and get the English translation (and reverse). History of translations is saved per user.

---

## Day 3 Done ✅

- `vocabulary` and `user_vocabulary` tables created
- `GET /vocabulary/today` working (protected)
- `POST /vocabulary/learned` working
- VocabularyScreen showing word card with Marathi meaning
- Mark as Learned button — turns green, persists via DB

---

## What We Build Today

```
Home Screen → Translator Screen
                    ↓
           User types: "नमस्कार"
           Selects direction: Marathi → English
                    ↓
           POST /translate    ← protected route (needs JWT)
                    ↓
           Searches translations table (case-insensitive)
                    ↓
           Returns: "Hello / Good morning"
           Saves to user_translations history
                    ↓
           "Practice this sentence" button  ← links to AI Chat (Day 5)
```

---

## Big Picture: How the Translator Works (MVP 1)

```
User Input (Marathi or English text)
         │
         ▼
POST /translate  { text: "नमस्कार", direction: "mr-en" }
         │
         ├── authenticate middleware (verify JWT)
         │
         ├── translateController.ts
         │        │
         │        ├── Validate input (empty check)
         │        ├── ILIKE search in translations table
         │        │       WHERE LOWER(marathi_text) = LOWER($1)   ← case-insensitive
         │        ├── If found  → return translation
         │        ├── If not found → 404 "not in library yet"
         │        └── Save to user_translations (history)
         │
         └── JSON response → Frontend shows result card
```

**MVP 1 vs MVP 2:**
- MVP 1 (today): Static phrase library — pre-seeded Marathi/English pairs in DB
- MVP 2 (later): Replace DB lookup with LLM API call — Python/AI module handles it

The backend contract (`POST /translate`) stays the same. Only the controller internals change. Frontend never knows the difference.

---

## Folder Structure After Today

```
backend/src/
├── routes/
│   ├── auth.ts              ✅ done
│   ├── vocabulary.ts        ✅ done
│   └── translate.ts         ← NEW
├── controllers/
│   ├── authController.ts    ✅ done
│   ├── vocabularyController.ts ✅ done
│   └── translateController.ts  ← NEW
├── middleware/
│   └── auth.ts              ✅ done
├── db/
│   └── index.ts             ✅ done
└── index.ts                 ← update: add translate routes

frontend/screens/
├── WelcomeScreen.tsx        ✅ done
├── RegisterScreen.tsx       ✅ done
├── LoginScreen.tsx          ✅ done
├── HomeScreen.tsx           ✅ done (update: Translate card navigates)
├── VocabularyScreen.tsx     ✅ done
└── TranslatorScreen.tsx     ← NEW
```

---

## CONCEPT: What Changes vs Day 3

Day 3 was read-heavy (fetch word, show it).
Day 4 is write-and-read (user types → backend processes → frontend shows result + saves history).

New patterns you'll see today:
- **User input handling** → `TextInput` controlled component in React Native
- **POST body with user-typed data** → `req.body.text` in Node.js
- **`ILIKE`** → PostgreSQL case-insensitive search (new SQL concept)
- **TypeScript union types** → `'mr-en' | 'en-mr'` to restrict allowed values
- **History table** → saving every user action to DB (audit trail pattern)

---

## Step 1 — Create Database Tables

### CONCEPT: Two New Tables

| Table | Purpose |
|-------|---------|
| `translations` | The phrase library — Marathi ↔ English pairs. Shared for all users. Seeded manually in MVP 1. |
| `user_translations` | Each user's translation history — what they searched, what result they got. |

**Why separate history table?**
Same reason as `user_vocabulary` — the master data (`translations`) is shared globally. User-specific actions go in a separate junction-style table. Clean separation.

**Laravel analogy:**
```php
// translations = static lookup table (like a config/seed table)
// user_translations = pivot/activity log table per user
```

Open pgAdmin → Query Tool → run:

```sql
-- ─────────────────────────────────────────────────────
-- Translations table: phrase library (Marathi ↔ English)
-- ─────────────────────────────────────────────────────
-- MySQL equivalent:
-- CREATE TABLE translations (
--   id INT AUTO_INCREMENT PRIMARY KEY,
--   marathi_text TEXT NOT NULL,
--   english_text TEXT NOT NULL,
--   category VARCHAR(50) DEFAULT 'general',
--   created_at DATETIME DEFAULT CURRENT_TIMESTAMP
-- );

-- PostgreSQL:
CREATE TABLE translations (
  id SERIAL PRIMARY KEY,
  marathi_text TEXT NOT NULL,
  english_text TEXT NOT NULL,
  category VARCHAR(50) DEFAULT 'general',
  created_at TIMESTAMP DEFAULT NOW()
);

-- ─────────────────────────────────────────────────────
-- User translations table: per-user search history
-- ─────────────────────────────────────────────────────
-- MySQL equivalent:
-- CREATE TABLE user_translations (
--   id INT AUTO_INCREMENT PRIMARY KEY,
--   user_id INT,
--   translation_id INT,
--   query_text TEXT NOT NULL,
--   result_text TEXT NOT NULL,
--   direction VARCHAR(10) NOT NULL,
--   created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
--   FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
--   FOREIGN KEY (translation_id) REFERENCES translations(id) ON DELETE SET NULL
-- );

-- PostgreSQL:
CREATE TABLE user_translations (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  translation_id INTEGER REFERENCES translations(id) ON DELETE SET NULL,
  query_text TEXT NOT NULL,       -- what the user typed
  result_text TEXT NOT NULL,      -- what was returned to them
  direction VARCHAR(10) NOT NULL, -- 'mr-en' or 'en-mr'
  created_at TIMESTAMP DEFAULT NOW()
);
```

**Why `ON DELETE SET NULL` on translation_id:**
If a translation entry is deleted from the library, we don't want to delete the user's history entry too — we just set `translation_id` to NULL. The user still sees they searched for something; we just lose the link to the library entry.

**Compare with Day 3:**
Day 3 used `ON DELETE CASCADE` on `user_vocabulary` — delete the word → delete the learned record. Here we use `SET NULL` — history is preserved even if the source phrase is removed.

Verify tables:
```sql
SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' ORDER BY table_name;
```

---

## Step 2 — Seed Translation Data

### CONCEPT: Categories for Organized Data

We group phrases into categories: `greeting`, `daily`, `learning`, `work`, `numbers`.
This lets us later filter by category (e.g. "show me only greetings").

The category column has `DEFAULT 'general'` — if we don't specify, it goes to general.

```sql
-- Greetings
INSERT INTO translations (marathi_text, english_text, category) VALUES
('नमस्कार',                   'Hello / Good morning',                  'greeting'),
('धन्यवाद',                   'Thank you',                             'greeting'),
('कृपया',                     'Please',                                'greeting'),
('माफ करा',                   'Excuse me / Sorry',                     'greeting'),
('होय',                       'Yes',                                   'greeting'),
('नाही',                      'No',                                    'greeting'),
('ठीक आहे',                   'It is okay / Alright',                  'greeting'),
('भेटू पुन्हा',                'See you again',                         'greeting');

-- Daily life
INSERT INTO translations (marathi_text, english_text, category) VALUES
('मला भूक लागली आहे',         'I am hungry',                           'daily'),
('मला तहान लागली आहे',        'I am thirsty',                          'daily'),
('पाणी द्या',                 'Please give me water',                  'daily'),
('मला मदत करा',               'Please help me',                        'daily'),
('किती किंमत आहे',            'How much does it cost',                 'daily'),
('दुकान कुठे आहे',            'Where is the shop',                     'daily'),
('मी घरी जातो',               'I am going home',                       'daily');

-- Learning English
INSERT INTO translations (marathi_text, english_text, category) VALUES
('मला इंग्रजी शिकायचे आहे',   'I want to learn English',               'learning'),
('पुन्हा सांगा',               'Please say it again',                   'learning'),
('मला समजले',                 'I understood',                          'learning'),
('मला समजले नाही',            'I did not understand',                  'learning'),
('हळू बोला',                  'Please speak slowly',                   'learning'),
('हे इंग्रजीत काय आहे',       'What is this in English',               'learning'),
('मी चुकीचे बोललो का',        'Did I say it wrong',                    'learning');

-- Work / Office
INSERT INTO translations (marathi_text, english_text, category) VALUES
('बैठक',                      'Meeting',                               'work'),
('काम',                       'Work / Task',                           'work'),
('वेळ',                       'Time',                                  'work'),
('अहवाल',                     'Report',                                'work'),
('संगणक',                     'Computer',                              'work'),
('ईमेल',                      'Email',                                 'work'),
('मला उशीर झाला',             'I am late',                             'work');

-- Common English words users might search (en-mr direction)
INSERT INTO translations (marathi_text, english_text, category) VALUES
('आत्मविश्वास',               'Confidence',                            'vocabulary'),
('संधी',                      'Opportunity',                           'vocabulary'),
('समर्पण',                    'Dedication',                            'vocabulary'),
('यश',                        'Achievement',                           'vocabulary'),
('संवाद',                     'Communication',                         'vocabulary');
```

Verify data:
```sql
SELECT id, marathi_text, english_text, category FROM translations ORDER BY category, id;

-- Count by category:
SELECT category, COUNT(*) as total FROM translations GROUP BY category ORDER BY category;
```

---

## Step 3 — Create Translate Route

### CONCEPT: TypeScript Union Type for Direction

Before writing the route, understand this TypeScript concept you'll see in the controller:

```typescript
// Plain JavaScript — direction can be ANY string (error-prone)
let direction = "mr-en";
direction = "oops-typo";   // JS won't complain — bug at runtime

// TypeScript Union Type — direction can ONLY be one of these two values
type Direction = 'mr-en' | 'en-mr';
let direction: Direction = "mr-en";      // OK
let direction2: Direction = "oops-typo"; // TS ERROR at compile time — caught early
```

The `|` symbol means "or". TypeScript enforces it at compile time — if you pass any other string, it refuses to compile.

**Laravel analogy:**
```php
// Laravel validation equivalent
$request->validate(['direction' => 'required|in:mr-en,en-mr']);
// Same idea: restrict to only allowed values
```

---

Create file `backend/src/routes/translate.ts`:

```typescript
import { Router } from 'express';
// All three functions from the controller (we'll create this next)
import { translate, getHistory } from '../controllers/translateController';
// Same authenticate middleware from Day 2 — protects these routes
import { authenticate } from '../middleware/auth';

const router = Router();

// POST /translate — main translation endpoint
// Protected: we need userId to save history
router.post('/', authenticate, translate);

// GET /translate/history — user's past translations
// Protected: each user sees only their own history
router.get('/history', authenticate, getHistory);

export default router;
```

**Route pattern note:**
In `index.ts` we'll register this as `app.use('/translate', translateRoutes)`.

So:
- `router.post('/')` → becomes `POST /translate`
- `router.get('/history')` → becomes `GET /translate/history`

The prefix `/translate` is added by `app.use()` in index.ts — not in the route file itself.

---

## Step 4 — Create Translate Controller

### CONCEPT: `ILIKE` — PostgreSQL Case-Insensitive Search

One of the most important PostgreSQL differences:

```sql
-- MySQL: LIKE is case-insensitive by default (depends on collation)
SELECT * FROM translations WHERE marathi_text LIKE 'नमस्कार';
SELECT * FROM translations WHERE marathi_text LIKE 'नमस्कार'; -- MySQL: also works

-- PostgreSQL: LIKE is case-SENSITIVE
SELECT * FROM translations WHERE marathi_text LIKE 'hello';    -- finds "hello"
SELECT * FROM translations WHERE marathi_text LIKE 'HELLO';    -- finds NOTHING

-- PostgreSQL ILIKE = case-insensitive version of LIKE
SELECT * FROM translations WHERE marathi_text ILIKE 'hello';   -- finds "hello" AND "Hello"

-- For exact match (not partial):
SELECT * FROM translations WHERE LOWER(marathi_text) = LOWER($1);
-- LOWER() converts both sides to lowercase before comparing
```

We use `LOWER(column) = LOWER($1)` for exact match (user types full phrase).
We'll add `TRIM($1)` too — removes accidental leading/trailing spaces from user input.

---

### CONCEPT: Conditional SQL Query Based on Direction

The direction (`mr-en` or `en-mr`) determines which column to search:
- `mr-en`: search `marathi_text` column → return `english_text`
- `en-mr`: search `english_text` column → return `marathi_text`

```typescript
// JavaScript ternary operator — same as PHP ternary
const column = direction === 'mr-en' ? 'marathi_text' : 'english_text';

// PHP equivalent:
// $column = $direction === 'mr-en' ? 'marathi_text' : 'english_text';
```

We build the SQL query dynamically based on direction. This is safe because `direction` is validated first (not raw user input going into SQL).

---

### CONCEPT: `trim()` and `toLowerCase()` — Input Sanitization

```typescript
const text = req.body.text;         // user typed: "  नमस्कार  " (with spaces)
const clean = text.trim();          // "नमस्कार" (spaces removed)
const lower = clean.toLowerCase();  // "नमस्कार" (lowercase — doesn't change Marathi, but helps English)
```

Always sanitize user input before using it. `trim()` removes whitespace. `toLowerCase()` normalizes case.

**PHP equivalent:**
```php
$text = trim($request->input('text'));
$lower = strtolower($text);
```

---

Create file `backend/src/controllers/translateController.ts`:

```typescript
import { Response } from 'express';
import pool from '../db';
import { AuthRequest } from '../middleware/auth';

// TypeScript Union Type — direction can ONLY be these two strings
// Anything else = TypeScript compile error
type Direction = 'mr-en' | 'en-mr';

// ─────────────────────────────────────────────
// POST /translate
// Who calls this: TranslatorScreen when user taps "Translate"
// Body: { text: string, direction: 'mr-en' | 'en-mr' }
// What it does: finds phrase in DB, saves to history, returns result
// ─────────────────────────────────────────────
export const translate = async (req: AuthRequest, res: Response) => {
  // Destructure from request body
  // TypeScript cast: tell TS that direction is of type Direction
  const { text, direction } = req.body as { text: string; direction: Direction };

  // ── Input Validation ──
  // .trim() removes leading/trailing whitespace from user input
  if (!text || !text.trim()) {
    res.status(400).json({ message: 'Text is required' });
    return;
  }

  // Validate direction is one of the two allowed values
  // Even though TypeScript enforces it at compile time, runtime validation
  // is still needed because Postman/external callers bypass TypeScript
  if (direction !== 'mr-en' && direction !== 'en-mr') {
    res.status(400).json({ message: 'direction must be mr-en or en-mr' });
    return;
  }

  // Sanitize: trim whitespace
  const cleanText = text.trim();

  try {
    // ── Dynamic column selection based on direction ──
    // mr-en: user typed Marathi → search marathi_text → return english_text
    // en-mr: user typed English → search english_text → return marathi_text
    const searchColumn = direction === 'mr-en' ? 'marathi_text' : 'english_text';
    const returnColumn = direction === 'mr-en' ? 'english_text' : 'marathi_text';

    // LOWER() on both sides = case-insensitive exact match
    // LOWER($1) = lowercase version of the user's input
    // This is PostgreSQL's way. MySQL LIKE is case-insensitive by default.
    // We use a template literal for column names (safe — not user input)
    // We use $1 for user text (parameterized — safe from SQL injection)
    const result = await pool.query(
      `SELECT id, ${returnColumn} AS translation, category
       FROM translations
       WHERE LOWER(${searchColumn}) = LOWER($1)
       LIMIT 1`,
      [cleanText]
    );

    // Translation not found in library
    if (result.rows.length === 0) {
      res.status(404).json({
        message: 'Translation not in library yet',
        hint: 'More phrases coming in MVP 2 with AI integration',
        searched: cleanText,
      });
      return;
    }

    const found = result.rows[0];
    const translationText = found.translation;

    // ── Save to user history ──
    // Even if we already returned above, we only reach here if translation was found
    // Always save what the user searched + what result they got
    await pool.query(
      `INSERT INTO user_translations (user_id, translation_id, query_text, result_text, direction)
       VALUES ($1, $2, $3, $4, $5)`,
      [req.userId, found.id, cleanText, translationText, direction]
    );

    // Return result to frontend
    res.json({
      query: cleanText,
      translation: translationText,
      direction,
      category: found.category,
    });
  } catch (err) {
    console.error('translate error:', err);
    res.status(500).json({ message: 'Server error' });
  }
};

// ─────────────────────────────────────────────
// GET /translate/history
// Who calls this: future History tab (not built yet, but API is ready)
// What it does: returns all past translations for this user
// ─────────────────────────────────────────────
export const getHistory = async (req: AuthRequest, res: Response) => {
  try {
    const result = await pool.query(
      `SELECT
         ut.id,
         ut.query_text,
         ut.result_text,
         ut.direction,
         ut.created_at,
         t.category
       FROM user_translations ut
       LEFT JOIN translations t ON ut.translation_id = t.id
       WHERE ut.user_id = $1
       ORDER BY ut.created_at DESC
       LIMIT 50`,
      [req.userId]
    );

    res.json({ history: result.rows });
  } catch (err) {
    console.error('getHistory error:', err);
    res.status(500).json({ message: 'Server error' });
  }
};
```

**Why `LEFT JOIN` here instead of `JOIN`:**
```sql
-- INNER JOIN (what we used in Day 3):
-- Only returns rows where BOTH tables have a match
-- If translation_id is NULL (phrase was deleted), row is excluded from results

-- LEFT JOIN:
-- Returns ALL rows from user_translations (left table)
-- Even if translation_id is NULL (right table has no match)
-- NULL category is returned — history is preserved
```

Day 3 used `JOIN` for vocabulary history — both IDs would always be valid.
Day 4 uses `LEFT JOIN` because `translation_id` can be NULL (we set `ON DELETE SET NULL`).

**Why `LIMIT 50`:**
Prevents returning thousands of rows if user has used the app a lot. Always paginate or limit history queries.

---

## Step 5 — Update `backend/src/index.ts`

### CONCEPT: Growing the Route Registry

Each day we add one new feature = one new `app.use()` line in index.ts.
This is like Laravel's `api.php` growing with new Route groups.

Add translate routes. Only two lines change:

```typescript
import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import pool from "./db";
import authRoutes from "./routes/auth";
import vocabularyRoutes from "./routes/vocabulary";
import translateRoutes from "./routes/translate";     // ← NEW import

dotenv.config();

const app = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());

// Routes
app.use('/auth', authRoutes);
app.use('/vocabulary', vocabularyRoutes);
app.use('/translate', translateRoutes);     // ← NEW: all translate routes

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

---

## Step 6 — Test with Postman

### Test: Translate Marathi → English

- POST `http://localhost:5000/translate`
- Headers: `Authorization: Bearer YOUR_TOKEN`
- Body (raw → JSON):
```json
{
  "text": "नमस्कार",
  "direction": "mr-en"
}
```

Expected response:
```json
{
  "query": "नमस्कार",
  "translation": "Hello / Good morning",
  "direction": "mr-en",
  "category": "greeting"
}
```

### Test: Translate English → Marathi

- POST `http://localhost:5000/translate`
- Body:
```json
{
  "text": "Confidence",
  "direction": "en-mr"
}
```

Expected:
```json
{
  "query": "Confidence",
  "translation": "आत्मविश्वास",
  "direction": "en-mr",
  "category": "vocabulary"
}
```

### Test: Not Found

- Body: `{ "text": "some unknown phrase", "direction": "mr-en" }`
- Expected 404:
```json
{
  "message": "Translation not in library yet",
  "hint": "More phrases coming in MVP 2 with AI integration",
  "searched": "some unknown phrase"
}
```

### Test: Without Token (middleware check)

- Remove Authorization header
- Expected 401:
```json
{ "message": "No token provided" }
```

### Test: History

- GET `http://localhost:5000/translate/history`
- Headers: `Authorization: Bearer YOUR_TOKEN`
- Expected: list of your previous translations

**Backend done ✅ — move to frontend**

---

## Step 7 — Frontend: Translator Screen

### CONCEPT: Controlled Component (TextInput)

In React Native, `TextInput` works as a "controlled component":

```typescript
// The input's VALUE is controlled by state
const [text, setText] = useState('');

<TextInput
  value={text}           // state drives what's shown
  onChangeText={setText} // every keystroke updates state
/>
```

**Why "controlled"?**
React is the single source of truth for the input's value. The state `text` and the displayed input always stay in sync. If you change `text` state from code (like clearing after submit), the input clears too.

**Laravel/HTML analogy:**
```html
<!-- HTML uncontrolled — form manages its own value -->
<input type="text" name="phrase" />

<!-- React controlled — state manages the value -->
<TextInput value={text} onChangeText={setText} />
```

---

### CONCEPT: Toggle Button State

We have two directions: `mr-en` and `en-mr`. Tapping a button toggles between them.

```typescript
// Union type: direction can ONLY be one of these two values
const [direction, setDirection] = useState<'mr-en' | 'en-mr'>('mr-en');

// Toggle function: flips between the two values
const toggleDirection = () => {
  setDirection(prev => prev === 'mr-en' ? 'en-mr' : 'mr-en');
};
// prev = current state value. Arrow function + prev = functional state update
// Safer than setDirection(direction === 'mr-en' ? ...) — avoids stale closure
```

**Why use `prev => ...` instead of reading `direction` directly?**
When state updates are batched or async, `direction` inside the callback might be stale. `prev` is always the latest value at the moment React processes the update. It's a React best practice.

---

### CONCEPT: `result` State — Three States of Async Data

The result of a translation has three possible states:

```typescript
const [result, setResult] = useState<any>(null);
// null    → no translation attempted yet (initial)
// object  → translation found successfully
// 'error' → translation failed or not found
```

We render different UI for each. This pattern is everywhere in React — you always think in states.

---

Create file `frontend/screens/TranslatorScreen.tsx`:

```typescript
import { useState } from 'react';
import {
  View,
  Text,
  TextInput,       // user input field — like <input type="text">
  StyleSheet,
  TouchableOpacity,
  ActivityIndicator,
  Alert,
  ScrollView,
} from 'react-native';
import { getToken } from '../utils/storage';

// TypeScript union type: direction can ONLY be these two values
type Direction = 'mr-en' | 'en-mr';

export default function TranslatorScreen({ navigation }: any) {
  // ── State declarations ──
  const [text, setText] = useState('');           // what user typed
  const [direction, setDirection] = useState<Direction>('mr-en');  // translation direction
  const [result, setResult] = useState<any>(null); // translation result object (null = no attempt yet)
  const [loading, setLoading] = useState(false);   // true while API call is in progress
  const [notFound, setNotFound] = useState(false); // true if 404 from API

  // Toggle between Marathi→English and English→Marathi
  // prev = functional update — always uses latest direction value (React best practice)
  const toggleDirection = () => {
    setDirection(prev => prev === 'mr-en' ? 'en-mr' : 'mr-en');
    setResult(null);    // clear result when direction changes
    setNotFound(false); // clear not-found message too
  };

  // ── Main translate function ──
  const handleTranslate = async () => {
    if (!text.trim()) {    // .trim() removes spaces — catches empty or whitespace-only input
      Alert.alert('Error', 'Please enter text to translate');
      return;
    }

    setLoading(true);
    setResult(null);     // clear previous result
    setNotFound(false);

    try {
      const token = await getToken();

      // POST /translate with body: { text, direction }
      const res = await fetch('http://localhost:5000/translate', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
        // JSON.stringify converts JS object to JSON string for HTTP body
        body: JSON.stringify({ text: text.trim(), direction }),
      });

      const data = await res.json();

      if (res.status === 404) {
        // Not in library — specific handling (not a server error)
        setNotFound(true);
        return;
      }

      if (!res.ok) {
        Alert.alert('Error', data.message || 'Translation failed');
        return;
      }

      setResult(data);    // triggers re-render with result card
    } catch (err) {
      Alert.alert('Error', 'Could not connect to server');
    } finally {
      setLoading(false);  // always runs — hides spinner
    }
  };

  // Clear everything and start fresh
  const handleClear = () => {
    setText('');
    setResult(null);
    setNotFound(false);
  };

  return (
    <ScrollView style={styles.container} contentContainerStyle={styles.content}>
      {/* Back button */}
      <TouchableOpacity onPress={() => navigation.goBack()} style={styles.backBtn}>
        <Text style={styles.backText}>← Home</Text>
      </TouchableOpacity>

      <Text style={styles.title}>Translator</Text>
      <Text style={styles.subtitle}>Marathi ↔ English phrase lookup</Text>

      {/* Direction toggle row */}
      <View style={styles.directionRow}>
        {/* Left label: source language */}
        <View style={[styles.langBadge, styles.activeBadge]}>
          <Text style={styles.activeLang}>
            {direction === 'mr-en' ? 'मराठी' : 'English'}
          </Text>
        </View>

        {/* Toggle button — swaps source and target */}
        <TouchableOpacity style={styles.swapBtn} onPress={toggleDirection}>
          <Text style={styles.swapText}>⇄</Text>
        </TouchableOpacity>

        {/* Right label: target language */}
        <View style={[styles.langBadge, styles.activeBadge]}>
          <Text style={styles.activeLang}>
            {direction === 'mr-en' ? 'English' : 'मराठी'}
          </Text>
        </View>
      </View>

      {/* Input area */}
      <View style={styles.inputCard}>
        {/* Controlled TextInput: value = state, onChangeText = state setter */}
        <TextInput
          style={styles.input}
          placeholder={direction === 'mr-en' ? 'मराठी वाक्य टाइप करा...' : 'Type English phrase...'}
          value={text}
          onChangeText={setText}             // every keystroke: setText(newValue) → re-render
          multiline                          // allows multiple lines
          numberOfLines={3}
          textAlignVertical="top"            // cursor starts at top-left (Android fix)
        />

        {/* Only show clear button if there's text */}
        {text.length > 0 && (
          <TouchableOpacity onPress={handleClear} style={styles.clearBtn}>
            <Text style={styles.clearText}>✕</Text>
          </TouchableOpacity>
        )}
      </View>

      {/* Translate button */}
      <TouchableOpacity
        style={[styles.translateBtn, loading && styles.btnDisabled]}
        onPress={handleTranslate}
        disabled={loading}
      >
        {loading ? (
          <ActivityIndicator color="#fff" />
        ) : (
          <Text style={styles.translateBtnText}>Translate</Text>
        )}
      </TouchableOpacity>

      {/* ── Conditional rendering: show result / not found / nothing ── */}

      {/* Case 1: Translation found — show result card */}
      {result && (
        <View style={styles.resultCard}>
          <Text style={styles.resultLabel}>
            {direction === 'mr-en' ? 'English' : 'मराठी'}
          </Text>
          <Text style={styles.resultText}>{result.translation}</Text>

          {/* Category badge */}
          <View style={styles.categoryBadge}>
            <Text style={styles.categoryText}>{result.category}</Text>
          </View>

          {/* Practice button — placeholder for Day 5 AI Chat */}
          <TouchableOpacity
            style={styles.practiceBtn}
            onPress={() => Alert.alert('Coming Day 5', 'AI Practice Chat is coming in Day 5!')}
          >
            <Text style={styles.practiceBtnText}>💬 Practice this sentence</Text>
          </TouchableOpacity>
        </View>
      )}

      {/* Case 2: Not found in library */}
      {notFound && (
        <View style={styles.notFoundCard}>
          <Text style={styles.notFoundTitle}>Not in library yet</Text>
          <Text style={styles.notFoundText}>
            This phrase isn't in our collection yet.
            AI-powered translation is coming in the next version!
          </Text>
          <Text style={styles.notFoundHint}>
            Try: नमस्कार, धन्यवाद, मला मदत करा, Confidence...
          </Text>
        </View>
      )}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#fff',
  },
  content: {
    padding: 24,
    paddingTop: 60,
  },
  backBtn: {
    marginBottom: 24,
  },
  backText: {
    color: '#4F46E5',
    fontSize: 15,
  },
  title: {
    fontSize: 28,
    fontWeight: 'bold',
    color: '#1a1a1a',
    marginBottom: 4,
  },
  subtitle: {
    fontSize: 14,
    color: '#888',
    marginBottom: 24,
  },
  directionRow: {
    flexDirection: 'row',     // horizontal layout (like CSS flex-direction: row)
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 16,
  },
  langBadge: {
    flex: 1,
    paddingVertical: 10,
    borderRadius: 10,
    alignItems: 'center',
  },
  activeBadge: {
    backgroundColor: '#F0EFFF',
  },
  activeLang: {
    fontSize: 15,
    fontWeight: '600',
    color: '#4F46E5',
  },
  swapBtn: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: '#4F46E5',
    alignItems: 'center',
    justifyContent: 'center',
    marginHorizontal: 10,
  },
  swapText: {
    color: '#fff',
    fontSize: 20,
  },
  inputCard: {
    borderWidth: 1,
    borderColor: '#ddd',
    borderRadius: 12,
    padding: 14,
    backgroundColor: '#fafafa',
    marginBottom: 16,
    position: 'relative',    // needed for absolute-positioned clear button
  },
  input: {
    fontSize: 16,
    color: '#1a1a1a',
    minHeight: 80,           // minimum height for multiline input
    paddingRight: 30,        // space for clear button
  },
  clearBtn: {
    position: 'absolute',    // floats over the input (like CSS position: absolute)
    top: 10,
    right: 10,
    padding: 4,
  },
  clearText: {
    fontSize: 16,
    color: '#aaa',
  },
  translateBtn: {
    backgroundColor: '#4F46E5',
    padding: 16,
    borderRadius: 12,
    alignItems: 'center',
    marginBottom: 24,
  },
  btnDisabled: {
    opacity: 0.6,
  },
  translateBtnText: {
    color: '#fff',
    fontSize: 16,
    fontWeight: '600',
  },
  resultCard: {
    backgroundColor: '#F0EFFF',
    borderRadius: 16,
    padding: 24,
    marginBottom: 16,
  },
  resultLabel: {
    fontSize: 12,
    color: '#888',
    textTransform: 'uppercase',
    letterSpacing: 1,
    marginBottom: 8,
  },
  resultText: {
    fontSize: 24,
    fontWeight: '600',
    color: '#1a1a1a',
    marginBottom: 16,
    lineHeight: 32,
  },
  categoryBadge: {
    alignSelf: 'flex-start',   // shrinks to content width (like CSS width: fit-content)
    backgroundColor: '#4F46E5',
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: 20,
    marginBottom: 16,
  },
  categoryText: {
    color: '#fff',
    fontSize: 12,
    textTransform: 'uppercase',
    letterSpacing: 1,
  },
  practiceBtn: {
    backgroundColor: '#fff',
    borderWidth: 1,
    borderColor: '#4F46E5',
    padding: 12,
    borderRadius: 10,
    alignItems: 'center',
  },
  practiceBtnText: {
    color: '#4F46E5',
    fontSize: 14,
    fontWeight: '500',
  },
  notFoundCard: {
    backgroundColor: '#FFF7ED',
    borderRadius: 16,
    padding: 20,
    borderWidth: 1,
    borderColor: '#FED7AA',
  },
  notFoundTitle: {
    fontSize: 16,
    fontWeight: '600',
    color: '#C2410C',
    marginBottom: 8,
  },
  notFoundText: {
    fontSize: 14,
    color: '#7C2D12',
    lineHeight: 22,
    marginBottom: 10,
  },
  notFoundHint: {
    fontSize: 13,
    color: '#9A3412',
    fontStyle: 'italic',
  },
});
```

---

## Step 8 — Update HomeScreen

### CONCEPT: Making a Card Navigable

Same pattern as Day 3 — change `<View>` to `<TouchableOpacity>` for the Translate card.

In `frontend/screens/HomeScreen.tsx`, find the Translate card and replace it:

```typescript
// Before (plain View — not clickable):
<View style={styles.card}>
  <Text style={styles.cardEmoji}>🔄</Text>
  <Text style={styles.cardTitle}>Translate</Text>
  <Text style={styles.cardSub}>Coming Day 4</Text>
</View>

// After (TouchableOpacity — navigates to Translator screen):
<TouchableOpacity
  style={styles.card}
  onPress={() => navigation.navigate('Translator')}
>
  <Text style={styles.cardEmoji}>🔄</Text>
  <Text style={styles.cardTitle}>Translate</Text>
  <Text style={styles.cardSub}>Tap to translate</Text>
</TouchableOpacity>
```

---

## Step 9 — Update App.tsx Navigation

Add `TranslatorScreen` to the navigator.

In `frontend/App.tsx`:

```typescript
// Add import at the top with other screen imports
import TranslatorScreen from './screens/TranslatorScreen';
```

Add screen to the navigator:

```typescript
<Stack.Navigator
  initialRouteName={initialRoute}
  screenOptions={{ headerShown: false }}
>
  <Stack.Screen name="Welcome" component={WelcomeScreen} />
  <Stack.Screen name="Register" component={RegisterScreen} />
  <Stack.Screen name="Login" component={LoginScreen} />
  <Stack.Screen name="Home" component={HomeScreen} />
  <Stack.Screen name="Vocabulary" component={VocabularyScreen} />
  <Stack.Screen name="Translator" component={TranslatorScreen} />  {/* ← NEW */}
</Stack.Navigator>
```

**What changes:** One import + one `<Stack.Screen>` line. Same as Day 3.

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
2. Tap "Translate" card
3. Translator screen opens — direction shows "मराठी ⇄ English"
4. Type `नमस्कार` → tap Translate
5. Result card shows "Hello / Good morning" with category badge "greeting"
6. Tap "Practice this sentence" → Alert "Coming Day 5"
7. Tap the swap button ⇄ → direction flips to "English ⇄ मराठी"
8. Type `Confidence` → tap Translate
9. Result: "आत्मविश्वास"
10. Type something not in library → not-found card shows (orange)

---

## Potential Bugs & Fixes

| Bug | Cause | Fix |
|-----|-------|-----|
| `Translation not in library yet` for a seeded phrase | Case mismatch — user typed differently | LOWER() handles it; check seed data for exact text |
| `401 Unauthorized` | Token missing | Make sure Authorization header sent |
| `relation translations does not exist` | Table not created | Run CREATE TABLE in pgAdmin again |
| Input not clearing after translate | State not reset | Call `setText('')` or use the clear button |
| Direction toggle clears result | Intentional — `setResult(null)` on toggle | Expected behavior |
| `Not in library` even though phrase is seeded | Extra spaces in input | .trim() handles it; check for hidden characters in seed data |
| `LEFT JOIN` returning null category | translation_id is NULL (phrase deleted) | Expected — history preserved, category just shows null |
| `multiline` TextInput overlapping | Missing `textAlignVertical: 'top'` | Add that style to fix Android cursor position |

---

## Quick Debug Checklist

1. Is backend running? → `http://localhost:5000/health`
2. Is translations table seeded? → `SELECT COUNT(*) FROM translations;` (should be 29+)
3. Is today's phrase in DB? → `SELECT * FROM translations WHERE marathi_text ILIKE '%नमस्कार%';`
4. Is token valid? → Login again, copy fresh token
5. Check terminal → `console.error` logs the exact DB error

---

## New SQL Concepts Summary (Day 4)

| Concept | MySQL | PostgreSQL |
|---------|-------|------------|
| Case-insensitive search | `LIKE` (default) | `ILIKE` |
| Case-insensitive exact match | `= 'value'` (default case-insensitive) | `LOWER(col) = LOWER($1)` |
| ON DELETE behavior | `ON DELETE CASCADE / SET NULL` | same syntax |
| LEFT JOIN | `LEFT JOIN` | `LEFT JOIN` — same |
| LIMIT on query | `LIMIT 50` | `LIMIT 50` — same |

---

## New TypeScript Concepts Summary (Day 4)

| Concept | JavaScript | TypeScript |
|---------|------------|------------|
| Union type | No equivalent | `type Direction = 'mr-en' \| 'en-mr'` |
| State with union type | `useState('mr-en')` | `useState<'mr-en' \| 'en-mr'>('mr-en')` |
| Type cast on req.body | No type info | `req.body as { text: string; direction: Direction }` |
| Functional state update | `setState(prev => ...)` | same pattern |

---

## New React Native Concepts Summary (Day 4)

| Concept | What it is | Used for |
|---------|-----------|---------|
| `TextInput` controlled | `value` + `onChangeText` | User typing in translator |
| `multiline` prop | TextInput allows newlines | Multi-line phrase input |
| `position: 'absolute'` | Floats element over others | Clear ✕ button in input |
| `alignSelf: 'flex-start'` | Shrink to content width | Category badge |
| `flexDirection: 'row'` | Horizontal layout | Direction toggle row |
| Conditional render `{condition && <Component />}` | Show/hide based on state | Result card, not-found card |
| Functional `setState(prev => ...)` | Safe state update | Toggle direction |

---

## Day 4 Checklist

- [ ] Step 1  — Create `translations` and `user_translations` tables
- [ ] Step 2  — Seed translation data (29+ phrases across categories)
- [ ] Step 3  — Create `src/routes/translate.ts`
- [ ] Step 4  — Create `src/controllers/translateController.ts`
- [ ] Step 5  — Update `src/index.ts` to include translate routes
- [ ] Step 6  — Test POST /translate and GET /translate/history in Postman
- [ ] Step 7  — Create `screens/TranslatorScreen.tsx`
- [ ] Step 8  — Update `HomeScreen.tsx` — Translate card navigates to Translator
- [ ] Step 9  — Update `App.tsx` — add Translator to navigator
- [ ] Step 10 — Full flow test: Home → Translate → type phrase → see result → toggle direction

---

## Day 5 Preview (Dec 4)

- AI Chat Tutor screen
- `POST /chat` → sends user message → returns AI response
- In MVP 1: pre-scripted responses based on keyword matching
- "Practice this sentence" button from Translator will navigate here
- Conversation history stored in DB
- User types in English, gets correction + encouragement in Marathi
