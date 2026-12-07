# hiSwara — Day 5 Guide (AI Chat Tutor + MVP Delivery)

**Date:** December 4, 2026
**Deadline:** December 5, 2026 — TOMORROW
**Goal Today:** Build the AI Chat Tutor. Connect everything. Ship MVP 1.

---

## Day 4 Done ✅

- `translations` and `user_translations` tables created
- `POST /translate` working (case-insensitive, Marathi ↔ English)
- `GET /translate/history` working
- TranslatorScreen with toggle direction, result card, not-found state
- Home → Translator → Translate phrase → result shows

---

## What We Build Today

```
Home Screen → AI Practice Card
                    ↓
           ChatScreen opens
                    ↓
           User types: "Hello, my name is Kishor"
                    ↓
           POST /chat/message  ← protected route (needs JWT)
                    ↓
           AI Engine (keyword matcher in MVP 1)
                    ↓
           Returns: "Great introduction! 👋 One tip: after your name,
                     you can add what you do — 'I am a developer.'
                     मराठी: खूप छान! तुम्ही इंग्रजी बोलत आहात!"
                    ↓
           Message saved to DB
           Chat bubbles update on screen

ALSO:
Translator → "Practice this sentence" → navigates to ChatScreen
             with the translated phrase pre-loaded
```

---

## MVP 1 Architecture: What the "AI" Actually Is

```
User Message
      │
      ▼
aiEngine.ts  ← keyword matcher (pure TypeScript function)
      │
      ├── checks: greeting? → encouraging hello response
      ├── checks: grammar mistake? → gentle correction
      ├── checks: vocabulary word? → usage example
      ├── checks: short message? → asks for more
      ├── checks: Marathi text? → nudge to English
      └── default → encouragement + keep going
      │
      ▼
Controller saves message + response to DB
      │
      ▼
Frontend shows response as chat bubble
```

**MVP 1 vs MVP 2 — The Clean Handoff:**

The backend controller calls `aiEngine.generateResponse(message)`.
In MVP 1: `aiEngine.ts` is a keyword matcher.
In MVP 2: `aiEngine.ts` is replaced with a Claude/LLM API call.

The controller, routes, and frontend NEVER change. Only `aiEngine.ts` is replaced.
This is called the **Strategy Pattern** — same interface, swappable implementation.

```typescript
// MVP 1 — aiEngine.ts
export function generateResponse(message: string): string {
  // keyword matching
  return "Keyword response";
}

// MVP 2 — aiEngine.ts (same function signature, different implementation)
export async function generateResponse(message: string): Promise<string> {
  const response = await claude.messages.create({ ... });
  return response.content[0].text;
}
```

---

## Folder Structure After Today

```
backend/src/
├── routes/
│   ├── auth.ts              ✅ done
│   ├── vocabulary.ts        ✅ done
│   ├── translate.ts         ✅ done
│   └── chat.ts              ← NEW
├── controllers/
│   ├── authController.ts    ✅ done
│   ├── vocabularyController.ts ✅ done
│   ├── translateController.ts  ✅ done
│   └── chatController.ts    ← NEW
├── utils/
│   └── aiEngine.ts          ← NEW (the response brain)
├── middleware/
│   └── auth.ts              ✅ done
├── db/
│   └── index.ts             ✅ done
└── index.ts                 ← update: add chat routes

frontend/screens/
├── WelcomeScreen.tsx        ✅ done
├── RegisterScreen.tsx       ✅ done
├── LoginScreen.tsx          ✅ done
├── HomeScreen.tsx           ✅ done (update: AI Practice card)
├── VocabularyScreen.tsx     ✅ done
├── TranslatorScreen.tsx     ✅ done (update: Practice button sends params)
└── ChatScreen.tsx           ← NEW
```

---

## CONCEPT: `utils/` Folder in Node.js

`utils/` = pure helper functions with no Express dependency.
They don't touch `req`, `res`, or database — just take input, return output.

```
controllers/ → HTTP layer    (req, res, DB calls)
utils/       → Logic layer   (pure functions, no HTTP, no DB)
routes/      → URL layer     (URL → controller mapping)
```

**Laravel analogy:**
```
app/Http/Controllers/ → Controllers
app/Services/         → Service classes (business logic)
app/Helpers/          → Helper functions
```

`aiEngine.ts` goes in `utils/` because it has no DB calls, no HTTP — it's pure logic.
Easy to test, easy to replace.

---

## Step 1 — Create Database Tables

### CONCEPT: CHECK Constraint

```sql
role VARCHAR(10) NOT NULL CHECK (role IN ('user', 'assistant'))
```

The `CHECK` constraint = DB-level validation. Even if a bug in Node.js tries to insert `role = 'admin'`, the DB rejects it.

**MySQL 5.7:** CHECK is PARSED but SILENTLY IGNORED (huge gotcha!).
**MySQL 8+:** CHECK is enforced.
**PostgreSQL:** CHECK is ALWAYS enforced (strict).

This is why PostgreSQL is safer for production apps — it enforces what you declare.

Open pgAdmin → Query Tool → run:

```sql
-- Chat sessions: one conversation = one session
-- A user can have many sessions (like separate WhatsApp conversations)
CREATE TABLE chat_sessions (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  title VARCHAR(255) DEFAULT 'Chat Session',
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
  -- No ON UPDATE CURRENT_TIMESTAMP in PostgreSQL
  -- We update manually in the controller
  -- MySQL has: DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- Chat messages: one row = one message
-- role = 'user' (what user typed) or 'assistant' (what AI replied)
CREATE TABLE chat_messages (
  id SERIAL PRIMARY KEY,
  session_id INTEGER REFERENCES chat_sessions(id) ON DELETE CASCADE,
  role VARCHAR(10) NOT NULL CHECK (role IN ('user', 'assistant')),
  content TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Index for fast session message queries (you will query this often)
CREATE INDEX IF NOT EXISTS idx_chat_messages_session_id ON chat_messages(session_id);
CREATE INDEX IF NOT EXISTS idx_chat_sessions_user_id ON chat_sessions(user_id);
```

Verify tables:
```sql
SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' ORDER BY table_name;
```

---

## Step 2 — Create the AI Engine

### CONCEPT: Pure Utility Function

This is not a controller. It has no `req` or `res`. It takes a string in, returns a string out.
Pure function = same input always gives same output. Easy to test, easy to replace.

```typescript
// Pure function signature — same interface in MVP 1 and MVP 2
// MVP 1: returns string directly (synchronous)
// MVP 2: returns Promise<string> (async LLM call)
generateResponse(userMessage: string): string
```

### CONCEPT: `Math.random()` for Response Variety

```typescript
const arr = ["Great!", "Well done!", "Keep going!"];
arr[Math.floor(Math.random() * arr.length)]
// Math.random() = 0 to 0.999...
// Math.random() * 3 = 0 to 2.999...
// Math.floor(...) = 0, 1, or 2  → valid array index
// Result: picks a random item from the array
```

**PHP equivalent:**
```php
$arr[array_rand($arr)];
// or
$arr[rand(0, count($arr) - 1)];
```

---

Create file `backend/src/utils/aiEngine.ts`:

```typescript
// ─────────────────────────────────────────────────────────────
// hiSwara AI Engine — MVP 1 (Keyword-Based Response System)
// ─────────────────────────────────────────────────────────────
// Who calls this: chatController.ts → generateResponse(userMessage)
// What it does: returns an encouraging English response + Marathi note
// MVP 2: this entire file is replaced with an LLM API call
//        The function signature stays the same — controller unchanged.
// ─────────────────────────────────────────────────────────────

// Response library — arrays of responses for variety
// Math.random() picks a different one each time
const RESPONSES = {
  greetings: [
    "Hello! 👋 Great to see you practicing English!\nमराठी: खूप छान! तुम्ही इंग्रजी बोलत आहात!",
    "Hi there! You're doing amazing. Keep going! 💪\nमराठी: शाब्बास! तुम्ही खूप चांगले करत आहात!",
    "Hey! Welcome to hiSwara practice! Ready to learn? 😊\nमराठी: स्वागत आहे! आज आपण खूप शिकू!",
  ],

  selfIntro: [
    "Perfect self-introduction! 🌟 You can make it even better by adding what you do — try: 'My name is [Name]. I am a [job] from [city].'\nमराठी: उत्तम! आपली ओळख आणखी सांगा!",
    "Great! You introduced yourself confidently! 💪 Now try: 'Nice to meet you. I work as a [job].'\nमराठी: खूप छान! आत्मविश्वासाने बोललात!",
  ],

  corrections: {
    // Common Marathi speaker mistakes in English
    haveAge: "Good try! 👍 Small correction: Don't say 'I have X years.' Say 'I am X years OLD.' The word 'old' is important!\nमराठी: जवळपास बरोबर आहे! 'I am 25 years old' असे म्हणा.",
    continuousHave: "Almost right! 💡 In English we say 'I HAVE' not 'I AM HAVING' for possession.\nExample: ✅ 'I have a pen.' ❌ 'I am having a pen.'\nमराठी: 'have' वापरा, 'am having' नाही.",
    dontVsDoesnt: "Good sentence! One fix: Use 'DOESN'T' (not 'don't') with he/she/it.\n✅ 'She doesn't know.' ❌ 'She don't know.'\nमराठी: 'she/he/it' सोबत 'doesn't' वापरा.",
    article: "Nice sentence! Small tip: Use 'THE' before specific places — 'I went to THE market / THE office / THE school.'\nमराठी: विशिष्ट जागेसाठी 'the' वापरा.",
    yesterday: "Great effort! 💡 'Yesterday' is past tense — use past form of verb.\n✅ 'Yesterday I WENT.' ❌ 'Yesterday I go.'\nमराठी: 'yesterday' सोबत भूतकाळ वापरा.",
  },

  vocabularyResponses: {
    confidence:    "Excellent use of 'CONFIDENCE'! 🌟 आत्मविश्वास — that's exactly what you're showing right now! Try this sentence: 'I speak English with confidence every day.'\nमराठी: 'Confidence' चा उत्तम वापर!",
    opportunity:   "Great word — 'OPPORTUNITY'! 🚀 संधी — Every conversation is an opportunity to improve! Try: 'Learning English is a great opportunity for my career.'\nमराठी: 'Opportunity' = संधी. छान!",
    dedication:    "Love that word — 'DEDICATION'! 💪 समर्पण — Your dedication to learning English is inspiring! Try: 'With dedication, anyone can learn a new language.'\nमराठी: तुमचे समर्पण खूप प्रेरणादायी आहे!",
    achievement:   "Wonderful — 'ACHIEVEMENT'! 🏆 यश — Learning English is your biggest achievement! Try: 'This is a great achievement for me.'\nमराठी: हे तुमचे खूप मोठे यश आहे!",
    communication: "Perfect word — 'COMMUNICATION'! 💬 संवाद — Good communication opens every door! Try: 'I want to improve my communication skills.'\nमराठी: चांगला संवाद सर्व दरवाजे उघडतो!",
  },

  shortMessage: [
    "Good start! Can you make it a full sentence? Try adding more words. For example, if you said 'Hello', say 'Hello, my name is [name] and I want to practice English.'\nमराठी: पूर्ण वाक्य सांगण्याचा प्रयत्न करा!",
    "Nice! Try to write a complete sentence — Subject + Verb + Object.\nExample: 'I [verb] [something] every day.'\nमराठी: पूर्ण वाक्य लिहा — कोण + काय करतो + काय.",
  ],

  marathiDetected: [
    "I see Marathi! 😊 That's your strength — now let's try saying the same in English! You can do it! 💪\nमराठी: इंग्रजीत सांगण्याचा प्रयत्न करा!",
    "Marathi spotted! 🌸 Great — now translate it to English. If you need help, use the Translator screen first, then come back and practice!\nमराठी: Translator वापरा आणि मग इंग्रजीत सांगा!",
  ],

  practiceMode: [
    "That's a great sentence to practice! 🎯 Say it out loud 3 times. Then try using it in a new sentence about YOUR life.\nमराठी: हे वाक्य ३ वेळा म्हणा. मग तुमच्या आयुष्याबद्दल वापरा!",
    "Perfect sentence to practice! 💪 Now make it personal — replace the subject with your own experience.\nमराठी: हे वाक्य स्वतःबद्दल सांगण्यासाठी वापरा!",
  ],

  encouragement: [
    "Well done! You're making great progress! 🌟 Every sentence you write builds your confidence.\nमराठी: खूप छान! प्रत्येक वाक्य तुमचा आत्मविश्वास वाढवतो!",
    "Excellent! Keep writing in English every day — that's how fluency happens! 🚀\nमराठी: दररोज इंग्रजी लिहा — असेच प्रगती होते!",
    "Great job! You're thinking in English — that's the most important step! 🧠\nमराठी: तुम्ही इंग्रजीत विचार करत आहात — हीच सर्वात महत्त्वाची पायरी आहे!",
    "Fantastic! You're on the right path. hiSwara is proud of you! 💙\nमराठी: शाब्बास! तुम्ही योग्य दिशेने जात आहात!",
  ],

  greetingResponse: "Good morning / afternoon / evening to you too! 🌞 In English we say:\n• Morning: 'Good morning!'\n• Afternoon: 'Good afternoon!'\n• Evening: 'Good evening!'\nWhich time is it where you are?\nमराठी: सकाळी, दुपारी, संध्याकाळी वेगळे अभिवादन असते!",

  questionAboutEnglish: "Great question! 💡 The best way to learn English is:\n1. Practice daily (even 10 minutes)\n2. Think in English, not translate\n3. Don't fear mistakes — they help you learn!\nमराठी: रोज सराव करा. चुका झाल्या तरी चालतील!",

  default: [
    "That's interesting! 😊 Can you tell me more about it in English? Try to describe it with at least 2-3 sentences.\nमराठी: आणखी सांगा! 2-3 वाक्ये लिहण्याचा प्रयत्न करा.",
    "Good effort! 💪 Now try to expand — add WHY or HOW to your sentence.\nExample: 'I like cricket BECAUSE it teaches teamwork.'\nमराठी: 'because' किंवा 'so that' वापरून वाक्य वाढवा!",
    "Keep going! 🌟 You're practicing, and that's what matters most. Try writing one more sentence continuing your thought.\nमराठी: छान! अजून एक वाक्य लिहण्याचा प्रयत्न करा.",
  ],
};

// Helper: pick random item from array
// TypeScript generic <T>: works with any array type
function pick<T>(arr: T[]): T {
  return arr[Math.floor(Math.random() * arr.length)];
}

// ─────────────────────────────────────────────────────────────
// MAIN FUNCTION — called by chatController
// Input:  user's message string
// Output: AI response string
// ─────────────────────────────────────────────────────────────
export function generateResponse(message: string): string {
  // Normalize: lowercase + trim for matching
  // We don't modify the original message — just create a normalized copy for checks
  const lower = message.toLowerCase().trim();

  // ── 1. Empty or too short ──
  if (!lower || lower.length < 2) {
    return "Please type something! I'm here to help you practice English. 😊\nमराठी: काहीतरी लिहा — मी तुम्हाला मदत करायला इथे आहे!";
  }

  // ── 2. Greetings ──
  if (/\b(hello|hi|hey|good morning|good evening|good afternoon|namaste|namaskar)\b/.test(lower)) {
    if (lower.includes('morning') || lower.includes('evening') || lower.includes('afternoon')) {
      return RESPONSES.greetingResponse;
    }
    return pick(RESPONSES.greetings);
  }

  // ── 3. Self Introduction ──
  if (/\bmy name is\b|\bi am from\b|\bi live in\b/.test(lower)) {
    return pick(RESPONSES.selfIntro);
  }

  // ── 4. Question about learning English ──
  if (/how (do i|can i|to) (learn|improve|speak|practice) english/.test(lower) ||
      /what is the best way/.test(lower)) {
    return RESPONSES.questionAboutEnglish;
  }

  // ── 5. Grammar mistake checks ──
  // "I have 25 years" → should be "I am 25 years old"
  if (/i have \d+ years/.test(lower)) {
    return RESPONSES.corrections.haveAge;
  }
  // "I am having" (possession) → should be "I have"
  if (/i am having (a |an |the )?\w+/.test(lower) && !/fun|time|good|bad/.test(lower)) {
    return RESPONSES.corrections.continuousHave;
  }
  // "she/he don't" → should be "doesn't"
  if (/\b(she|he|it) don't\b/.test(lower)) {
    return RESPONSES.corrections.dontVsDoesnt;
  }
  // "went to market" without article
  if (/went to (market|office|hospital|school|temple|station)\b/.test(lower) &&
      !/went to the/.test(lower)) {
    return RESPONSES.corrections.article;
  }
  // "yesterday I go" (wrong tense)
  if (/yesterday i (go|eat|drink|come|see|do)\b/.test(lower)) {
    return RESPONSES.corrections.yesterday;
  }

  // ── 6. Vocabulary word usage ──
  if (/\bconfidence\b/.test(lower))    return RESPONSES.vocabularyResponses.confidence;
  if (/\bopportunity\b/.test(lower))   return RESPONSES.vocabularyResponses.opportunity;
  if (/\bdedication\b/.test(lower))    return RESPONSES.vocabularyResponses.dedication;
  if (/\bachievement\b/.test(lower))   return RESPONSES.vocabularyResponses.achievement;
  if (/\bcommunication\b/.test(lower)) return RESPONSES.vocabularyResponses.communication;

  // ── 7. Practice mode (from Translator "Practice this sentence") ──
  if (/\bpractice\b|\bhelp me (say|use|write)\b|\bcan you help\b/.test(lower)) {
    return pick(RESPONSES.practiceMode);
  }

  // ── 8. Marathi text detected (Devanagari Unicode range: ऀ-ॿ) ──
  if (/[ऀ-ॿ]/.test(message)) {
    return pick(RESPONSES.marathiDetected);
  }

  // ── 9. Very short message (1-2 words) — encourage more ──
  if (lower.split(' ').length <= 2) {
    return pick(RESPONSES.shortMessage);
  }

  // ── 10. Default — general encouragement ──
  return pick(RESPONSES.encouragement);
}
```

---

## Step 3 — Create Chat Routes

### CONCEPT: RESTful Route Design

```
POST /chat/session         → create new conversation session
POST /chat/message         → send a message in a session
GET  /chat/sessions        → list all my sessions
GET  /chat/session/:id     → get all messages in one session
```

`:id` is a **route parameter** — a dynamic part of the URL.
`/chat/session/5` → `req.params.id = "5"`.

**Laravel analogy:**
```php
Route::get('/chat/session/{id}', [ChatController::class, 'getSession']);
// $id = $request->route('id');
```

**Express:**
```typescript
router.get('/session/:id', authenticate, getSession);
// req.params.id = "5"
```

---

Create file `backend/src/routes/chat.ts`:

```typescript
import { Router } from 'express';
import {
  createSession,
  sendMessage,
  getSessions,
  getSession,
} from '../controllers/chatController';
import { authenticate } from '../middleware/auth';

const router = Router();

// All chat routes are protected — user must be logged in
// POST /chat/session     → create new session
router.post('/session', authenticate, createSession);

// POST /chat/message     → send message + get AI response
router.post('/message', authenticate, sendMessage);

// GET  /chat/sessions    → list user's sessions
router.get('/sessions', authenticate, getSessions);

// GET  /chat/session/:id → get messages in a session
// :id = route parameter (dynamic — becomes req.params.id in controller)
router.get('/session/:id', authenticate, getSession);

export default router;
```

---

## Step 4 — Create Chat Controller

### CONCEPT: `req.params` vs `req.body` vs `req.query`

Three ways data comes from the frontend:

```typescript
// 1. req.params → from URL path  → /session/:id  → req.params.id
// 2. req.body   → from POST body → { text: "Hello" } → req.body.text
// 3. req.query  → from URL query → /sessions?page=2 → req.query.page

// Laravel equivalents:
// $id = $request->route('id');       → route param
// $text = $request->input('text');   → body/query
// $page = $request->query('page');   → query string
```

---

### CONCEPT: `parseInt()` — String to Number

Route params always come as strings even if they look like numbers.
`req.params.id` = `"5"` (string), not `5` (number).
PostgreSQL `INTEGER` column needs a number.

```typescript
// Without parseInt: SQL gets "5" (string) → might fail or behave unexpectedly
pool.query('SELECT * WHERE id = $1', [req.params.id]);    // risky

// With parseInt: SQL gets 5 (number) → clean
const sessionId = parseInt(req.params.id, 10);
pool.query('SELECT * WHERE id = $1', [sessionId]);        // safe

// parseInt(string, radix)
// radix = 10 means base 10 (decimal) — always pass 10 to be explicit
// PHP equivalent: (int) $request->route('id')
```

---

Create file `backend/src/controllers/chatController.ts`:

```typescript
import { Response } from 'express';
import pool from '../db';
import { AuthRequest } from '../middleware/auth';
import { generateResponse } from '../utils/aiEngine';

// ─────────────────────────────────────────
// POST /chat/session
// Who calls this: ChatScreen when it first opens (creates session if none)
// What it does: creates a new chat session for the user
// ─────────────────────────────────────────
export const createSession = async (req: AuthRequest, res: Response) => {
  const { title = 'Practice Session' } = req.body;

  try {
    // RETURNING id, created_at → get new row data without a second SELECT query
    // MySQL equivalent: INSERT then SELECT LAST_INSERT_ID()
    const result = await pool.query(
      `INSERT INTO chat_sessions (user_id, title)
       VALUES ($1, $2)
       RETURNING id, title, created_at`,
      [req.userId, title]
    );

    res.status(201).json({ session: result.rows[0] });
  } catch (err) {
    console.error('createSession error:', err);
    res.status(500).json({ message: 'Server error' });
  }
};

// ─────────────────────────────────────────
// POST /chat/message
// Who calls this: ChatScreen when user taps Send
// Body: { session_id: number, content: string }
// What it does:
//   1. Saves user's message
//   2. Generates AI response (aiEngine)
//   3. Saves AI response
//   4. Updates session's updated_at
//   5. Returns both messages
// ─────────────────────────────────────────
export const sendMessage = async (req: AuthRequest, res: Response) => {
  const { session_id, content } = req.body;

  if (!session_id || !content?.trim()) {
    res.status(400).json({ message: 'session_id and content are required' });
    return;
  }

  try {
    // Verify session belongs to this user (security check)
    // A user should not be able to send to another user's session
    const sessionCheck = await pool.query(
      'SELECT id FROM chat_sessions WHERE id = $1 AND user_id = $2',
      [session_id, req.userId]
    );

    if (sessionCheck.rows.length === 0) {
      res.status(403).json({ message: 'Session not found or unauthorized' });
      return;
    }

    // Save user message to DB
    const userMsgResult = await pool.query(
      `INSERT INTO chat_messages (session_id, role, content)
       VALUES ($1, 'user', $2)
       RETURNING id, role, content, created_at`,
      [session_id, content.trim()]
    );

    // Generate AI response (MVP 1: keyword engine, MVP 2: LLM API)
    // generateResponse is a pure function — no async needed in MVP 1
    const aiText = generateResponse(content.trim());

    // Save AI response to DB
    const aiMsgResult = await pool.query(
      `INSERT INTO chat_messages (session_id, role, content)
       VALUES ($1, 'assistant', $2)
       RETURNING id, role, content, created_at`,
      [session_id, aiText]
    );

    // Update session's updated_at (PostgreSQL has no ON UPDATE CURRENT_TIMESTAMP)
    // MySQL has it built-in: DATETIME ON UPDATE CURRENT_TIMESTAMP
    // PostgreSQL: must do it manually
    await pool.query(
      'UPDATE chat_sessions SET updated_at = NOW() WHERE id = $1',
      [session_id]
    );

    // Return both messages so frontend can display them immediately
    res.json({
      userMessage: userMsgResult.rows[0],
      aiMessage: aiMsgResult.rows[0],
    });
  } catch (err) {
    console.error('sendMessage error:', err);
    res.status(500).json({ message: 'Server error' });
  }
};

// ─────────────────────────────────────────
// GET /chat/sessions
// Who calls this: ChatScreen to find/create user's session
// What it does: returns all sessions for this user, newest first
// ─────────────────────────────────────────
export const getSessions = async (req: AuthRequest, res: Response) => {
  try {
    // GROUP BY: required in PostgreSQL for all non-aggregated columns
    // MySQL only requires GROUP BY on the primary key — PgSQL is stricter
    const result = await pool.query(
      `SELECT
         s.id,
         s.title,
         s.created_at,
         s.updated_at,
         COUNT(m.id) AS message_count
       FROM chat_sessions s
       LEFT JOIN chat_messages m ON s.id = m.session_id
       WHERE s.user_id = $1
       GROUP BY s.id, s.title, s.created_at, s.updated_at
       ORDER BY s.updated_at DESC`,
      [req.userId]
    );

    res.json({ sessions: result.rows });
  } catch (err) {
    console.error('getSessions error:', err);
    res.status(500).json({ message: 'Server error' });
  }
};

// ─────────────────────────────────────────
// GET /chat/session/:id
// Who calls this: ChatScreen when it loads messages for a session
// req.params.id = session ID from URL (always a STRING — parse to int)
// ─────────────────────────────────────────
export const getSession = async (req: AuthRequest, res: Response) => {
  // parseInt(string, radix) → converts "5" to 5
  // Route params are always strings even if they look like numbers
  // PHP equivalent: (int) $request->route('id')
  const sessionId = parseInt(req.params.id, 10);

  if (isNaN(sessionId)) {
    res.status(400).json({ message: 'Invalid session id' });
    return;
  }

  try {
    // Security check: verify session belongs to requesting user
    const sessionCheck = await pool.query(
      'SELECT id, title FROM chat_sessions WHERE id = $1 AND user_id = $2',
      [sessionId, req.userId]
    );

    if (sessionCheck.rows.length === 0) {
      res.status(404).json({ message: 'Session not found' });
      return;
    }

    // Get all messages — ORDER BY created_at ASC = chronological (oldest first)
    const messages = await pool.query(
      `SELECT id, role, content, created_at
       FROM chat_messages
       WHERE session_id = $1
       ORDER BY created_at ASC`,
      [sessionId]
    );

    res.json({
      session: sessionCheck.rows[0],
      messages: messages.rows,
    });
  } catch (err) {
    console.error('getSession error:', err);
    res.status(500).json({ message: 'Server error' });
  }
};
```

---

## Step 5 — Update `backend/src/index.ts`

Only two lines change — import and register:

```typescript
import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import pool from "./db";
import authRoutes from "./routes/auth";
import vocabularyRoutes from "./routes/vocabulary";
import translateRoutes from "./routes/translate";
import chatRoutes from "./routes/chat";       // ← NEW import

dotenv.config();

const app = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());

// Routes
app.use('/auth', authRoutes);
app.use('/vocabulary', vocabularyRoutes);
app.use('/translate', translateRoutes);
app.use('/chat', chatRoutes);               // ← NEW registration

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

**Step 6a — Login and copy token:**
- POST `http://localhost:5000/auth/login`
- Body: `{ "email": "kishor@test.com", "password": "test1234" }`
- Copy the token

**Step 6b — Create session:**
- POST `http://localhost:5000/chat/session`
- Headers: `Authorization: Bearer YOUR_TOKEN`
- Body: `{ "title": "My first practice" }`
- Copy the `id` from response

**Step 6c — Send a message:**
- POST `http://localhost:5000/chat/message`
- Headers: `Authorization: Bearer YOUR_TOKEN`
- Body:
```json
{
  "session_id": 1,
  "content": "Hello, my name is Kishor"
}
```
Expected response:
```json
{
  "userMessage": { "id": 1, "role": "user", "content": "Hello, my name is Kishor", "created_at": "..." },
  "aiMessage":   { "id": 2, "role": "assistant", "content": "Perfect self-introduction!...", "created_at": "..." }
}
```

**Step 6d — Test grammar correction:**
- Body: `{ "session_id": 1, "content": "She don't know the answer" }`
- Expect: correction about "doesn't"

**Step 6e — Test vocabulary:**
- Body: `{ "session_id": 1, "content": "I want to have more confidence" }`
- Expect: vocabulary response about confidence

**Step 6f — Get session messages:**
- GET `http://localhost:5000/chat/session/1`
- Headers: `Authorization: Bearer YOUR_TOKEN`
- Expect: session object + all messages array

**Backend done ✅ — move to frontend**

---

## Step 7 — Frontend: Chat Screen

### CONCEPT: `FlatList` vs `ScrollView`

```typescript
// ScrollView: renders ALL children at once — bad for lists
<ScrollView>
  {messages.map(m => <MessageBubble key={m.id} />)}  // 500 messages = 500 DOM nodes
</ScrollView>

// FlatList: renders only VISIBLE items — virtualization
<FlatList
  data={messages}
  renderItem={({ item }) => <MessageBubble message={item} />}
  keyExtractor={(item) => item.id.toString()}
/>
// Only ~15 message bubbles exist in memory at any time, regardless of list size
```

**Why FlatList for chat:**
Chat conversations can have hundreds of messages. FlatList only renders what's on screen. Scroll down = old items recycled. Much better performance.

**`keyExtractor`** — required by FlatList:
Every item needs a unique string key so React can track which items changed.
`(item) => item.id.toString()` → converts `5` (number) to `"5"` (string).

---

### CONCEPT: `KeyboardAvoidingView`

```typescript
import { KeyboardAvoidingView, Platform } from 'react-native';

<KeyboardAvoidingView
  behavior={Platform.OS === 'ios' ? 'padding' : 'height'}
>
  {/* content */}
</KeyboardAvoidingView>
```

On mobile, when the keyboard opens, it covers the bottom of the screen.
`KeyboardAvoidingView` automatically pushes content up so the input is visible.

`Platform.OS` = `'ios'` or `'android'` or `'web'`.
iOS needs `'padding'`. Android needs `'height'`. Web (Expo) doesn't need this but it doesn't break.

---

### CONCEPT: `useRef` — Access Component Instance

```typescript
const flatListRef = useRef<FlatList>(null);

// Later:
flatListRef.current?.scrollToEnd({ animated: true });
```

`useRef` = a box that holds a mutable value across renders WITHOUT causing re-renders.
`ref.current` = the actual instance of the component or value.

**When to use:**
- Scroll a FlatList programmatically
- Focus a TextInput programmatically
- Store a timer ID
- Store a previous value for comparison

**Laravel/PHP analogy:** No direct equivalent — this is a JavaScript-specific concept.
Think of it as a global variable that's scoped to this component and doesn't trigger render.

---

### CONCEPT: Navigation Params

When navigating from TranslatorScreen with a phrase to practice:

```typescript
// In TranslatorScreen — sender
navigation.navigate('Chat', { practiceText: result.translation });
//                            ^^^^^^^^^^^^^^^^ params object

// In ChatScreen — receiver
export default function ChatScreen({ navigation, route }: any) {
  const { practiceText } = route.params || {};
  //      ^^^^^^^^^^^ params from navigate() call
  //                                     ^^ fallback: empty object if no params
}
```

`route.params` = the object you passed to `navigate()`.
`|| {}` = safety fallback if screen is opened without params (from Home screen).

---

Create file `frontend/screens/ChatScreen.tsx`:

```typescript
import { useEffect, useRef, useState } from 'react';
import {
  View,
  Text,
  TextInput,
  FlatList,          // virtualized list — better than ScrollView for chat
  StyleSheet,
  TouchableOpacity,
  ActivityIndicator,
  KeyboardAvoidingView,  // pushes content up when keyboard opens
  Platform,         // 'ios' | 'android' | 'web' — for Platform.OS
  Alert,
} from 'react-native';
import { getToken } from '../utils/storage';

// TypeScript interface: defines the shape of a message object
// Like a Laravel model's fillable array — describes what a message looks like
interface Message {
  id: number;
  role: 'user' | 'assistant';   // union type — only these two values allowed
  content: string;
  created_at: string;
}

// navigation prop = from React Navigation (navigate, goBack)
// route prop = contains params passed from navigate()
export default function ChatScreen({ navigation, route }: any) {
  // Extract params passed from TranslatorScreen "Practice this sentence"
  // route.params is undefined if opened from Home → use || {} as fallback
  const { practiceText } = route.params || {};

  const [messages, setMessages] = useState<Message[]>([]);  // chat history
  const [input, setInput] = useState('');                    // current input text
  const [sessionId, setSessionId] = useState<number | null>(null);
  const [loading, setLoading] = useState(true);    // loading initial session
  const [sending, setSending] = useState(false);   // sending a message

  // useRef: holds FlatList instance for programmatic scrolling
  // Does NOT trigger re-render when changed
  const flatListRef = useRef<FlatList>(null);

  // useEffect: runs once on mount — create/load session, pre-fill if practiceText exists
  useEffect(() => {
    initSession();
  }, []);

  // If practiceText was passed from Translator, pre-fill the input
  useEffect(() => {
    if (practiceText) {
      setInput(`Can you help me practice: "${practiceText}"?`);
    }
  }, [practiceText]);

  // Create a new chat session on first open
  const initSession = async () => {
    try {
      const token = await getToken();

      // Create a new session
      const res = await fetch('http://localhost:5000/chat/session', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({ title: 'Practice Session' }),
      });

      const data = await res.json();

      if (!res.ok) {
        Alert.alert('Error', 'Could not start chat session');
        return;
      }

      setSessionId(data.session.id);

      // Add welcome message from AI (not saved to DB — just for UI)
      const welcomeMessage: Message = {
        id: 0,
        role: 'assistant',
        content: "नमस्कार! 👋 I'm your hiSwara English tutor!\n\nType anything in English and I'll help you improve. Don't worry about mistakes — that's how we learn! 💪\n\nमराठी: इंग्रजीत काहीही लिहा — मी मदत करेन!",
        created_at: new Date().toISOString(),
      };

      setMessages([welcomeMessage]);
    } catch (err) {
      Alert.alert('Error', 'Could not connect to server');
    } finally {
      setLoading(false);
    }
  };

  // Send message to backend
  const handleSend = async () => {
    if (!input.trim() || !sessionId || sending) return;

    const userText = input.trim();
    setInput('');      // clear input immediately — better UX
    setSending(true);

    // Optimistic UI: add user message to screen BEFORE API responds
    // This makes the app feel instant — message appears right away
    const tempUserMsg: Message = {
      id: Date.now(),            // temporary id — will be replaced when real id returns
      role: 'user',
      content: userText,
      created_at: new Date().toISOString(),
    };
    setMessages(prev => [...prev, tempUserMsg]);  // spread: creates new array + adds message

    // Scroll to bottom after adding message
    // setTimeout 0 = runs after current render cycle completes
    setTimeout(() => {
      flatListRef.current?.scrollToEnd({ animated: true });
    }, 100);

    try {
      const token = await getToken();
      const res = await fetch('http://localhost:5000/chat/message', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({ session_id: sessionId, content: userText }),
      });

      const data = await res.json();

      if (!res.ok) {
        Alert.alert('Error', data.message || 'Failed to send message');
        return;
      }

      // Replace temp user message with real one (has correct DB id)
      // Then add AI response
      setMessages(prev => [
        ...prev.filter(m => m.id !== tempUserMsg.id),  // remove temp message
        data.userMessage,                               // real user message from DB
        data.aiMessage,                                 // AI response from DB
      ]);

      // Scroll to bottom again after AI response
      setTimeout(() => {
        flatListRef.current?.scrollToEnd({ animated: true });
      }, 100);
    } catch (err) {
      Alert.alert('Error', 'Could not connect to server');
    } finally {
      setSending(false);
    }
  };

  // Render one chat message bubble
  // This function is passed to FlatList's renderItem prop
  const renderMessage = ({ item }: { item: Message }) => {
    const isUser = item.role === 'user';

    return (
      // Align user messages right, AI messages left
      // flexDirection row + justifyContent determines side
      <View style={[styles.messageRow, isUser ? styles.userRow : styles.aiRow]}>
        {/* AI avatar — only show on AI messages */}
        {!isUser && (
          <View style={styles.avatar}>
            <Text style={styles.avatarText}>🤖</Text>
          </View>
        )}

        {/* Message bubble */}
        <View style={[styles.bubble, isUser ? styles.userBubble : styles.aiBubble]}>
          <Text style={[styles.bubbleText, isUser ? styles.userText : styles.aiText]}>
            {item.content}
          </Text>
        </View>
      </View>
    );
  };

  if (loading) {
    return (
      <View style={styles.centered}>
        <ActivityIndicator size="large" color="#4F46E5" />
        <Text style={styles.loadingText}>Starting your session...</Text>
      </View>
    );
  }

  return (
    // KeyboardAvoidingView: pushes content up when keyboard opens
    // behavior differs by platform — Platform.OS detects iOS vs Android
    <KeyboardAvoidingView
      style={styles.container}
      behavior={Platform.OS === 'ios' ? 'padding' : 'height'}
    >
      {/* Header */}
      <View style={styles.header}>
        <TouchableOpacity onPress={() => navigation.goBack()}>
          <Text style={styles.backText}>← Back</Text>
        </TouchableOpacity>
        <Text style={styles.headerTitle}>AI Tutor</Text>
        {/* Sending indicator in header */}
        {sending && <ActivityIndicator size="small" color="#4F46E5" />}
      </View>

      {/* Message List */}
      {/* FlatList: virtualized — only renders visible messages (better than ScrollView) */}
      <FlatList
        ref={flatListRef}                 // useRef — for programmatic scrolling
        data={messages}                   // array of message objects
        renderItem={renderMessage}        // function that renders each item
        keyExtractor={(item) => item.id.toString()}  // unique string key per item
        style={styles.messageList}
        contentContainerStyle={styles.messageListContent}
        onContentSizeChange={() =>        // auto-scroll when content changes
          flatListRef.current?.scrollToEnd({ animated: false })
        }
      />

      {/* Typing indicator — shown while AI is "thinking" */}
      {sending && (
        <View style={styles.typingIndicator}>
          <Text style={styles.typingText}>AI is typing...</Text>
        </View>
      )}

      {/* Input Area */}
      <View style={styles.inputArea}>
        <TextInput
          style={styles.input}
          placeholder="Type in English..."
          value={input}
          onChangeText={setInput}
          multiline
          maxLength={500}                 // limit message length
          returnKeyType="send"            // changes keyboard "return" button to "send"
          onSubmitEditing={handleSend}    // submit on Enter key press
          blurOnSubmit={false}            // keep keyboard open after send
        />
        <TouchableOpacity
          style={[styles.sendBtn, (!input.trim() || sending) && styles.sendBtnDisabled]}
          onPress={handleSend}
          disabled={!input.trim() || sending}
        >
          <Text style={styles.sendBtnText}>↑</Text>
        </TouchableOpacity>
      </View>
    </KeyboardAvoidingView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#fff',
  },
  centered: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
    gap: 12,
  },
  loadingText: {
    color: '#888',
    fontSize: 14,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 16,
    paddingTop: 56,
    paddingBottom: 12,
    borderBottomWidth: 1,
    borderBottomColor: '#f0f0f0',
  },
  backText: {
    color: '#4F46E5',
    fontSize: 15,
  },
  headerTitle: {
    fontSize: 17,
    fontWeight: '600',
    color: '#1a1a1a',
  },
  messageList: {
    flex: 1,
  },
  messageListContent: {
    padding: 16,
    paddingBottom: 8,
  },
  messageRow: {
    flexDirection: 'row',
    marginBottom: 12,
    alignItems: 'flex-end',
  },
  userRow: {
    justifyContent: 'flex-end',   // push user bubble to the right
  },
  aiRow: {
    justifyContent: 'flex-start', // keep AI bubble on the left
  },
  avatar: {
    width: 32,
    height: 32,
    borderRadius: 16,
    backgroundColor: '#F0EFFF',
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: 8,
  },
  avatarText: {
    fontSize: 16,
  },
  bubble: {
    maxWidth: '75%',    // bubble doesn't take full width
    borderRadius: 16,
    padding: 12,
  },
  userBubble: {
    backgroundColor: '#4F46E5',
    borderBottomRightRadius: 4,  // "tail" on bottom-right for user
  },
  aiBubble: {
    backgroundColor: '#F5F5FF',
    borderBottomLeftRadius: 4,   // "tail" on bottom-left for AI
  },
  bubbleText: {
    fontSize: 15,
    lineHeight: 22,
  },
  userText: {
    color: '#fff',
  },
  aiText: {
    color: '#1a1a1a',
  },
  typingIndicator: {
    paddingHorizontal: 20,
    paddingBottom: 4,
  },
  typingText: {
    fontSize: 12,
    color: '#888',
    fontStyle: 'italic',
  },
  inputArea: {
    flexDirection: 'row',
    alignItems: 'flex-end',
    padding: 12,
    borderTopWidth: 1,
    borderTopColor: '#f0f0f0',
    gap: 8,
  },
  input: {
    flex: 1,
    borderWidth: 1,
    borderColor: '#ddd',
    borderRadius: 20,
    paddingHorizontal: 16,
    paddingVertical: 10,
    fontSize: 15,
    maxHeight: 100,          // caps input at ~4 lines before scrolling
    backgroundColor: '#fafafa',
  },
  sendBtn: {
    width: 42,
    height: 42,
    borderRadius: 21,
    backgroundColor: '#4F46E5',
    alignItems: 'center',
    justifyContent: 'center',
  },
  sendBtnDisabled: {
    backgroundColor: '#c7c7c7',
  },
  sendBtnText: {
    color: '#fff',
    fontSize: 20,
    fontWeight: 'bold',
  },
});
```

---

## Step 8 — Update TranslatorScreen (Practice Button)

### CONCEPT: Passing Data Between Screens with `navigate()`

```typescript
// From TranslatorScreen — SENDING data:
navigation.navigate('Chat', { practiceText: result.translation });
//                  ^^^^^^   ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
//                  screen   params object (any key-value pairs)

// In ChatScreen — RECEIVING data:
const { practiceText } = route.params || {};
```

This is React Navigation's way of passing state between screens.
Like Laravel's `redirect()->with('key', 'value')` but for mobile screens.

In `frontend/screens/TranslatorScreen.tsx`, find the Practice button and update `onPress`:

```typescript
// Find this line in TranslatorScreen:
onPress={() => Alert.alert('Coming Day 5', 'AI Practice Chat is coming in Day 5!')}

// Replace it with this:
onPress={() => navigation.navigate('Chat', { practiceText: result.translation })}
```

That's the only change to TranslatorScreen — one line. The button now actually works.

---

## Step 9 — Update HomeScreen

In `frontend/screens/HomeScreen.tsx`, update the AI Practice card:

```typescript
// Before (plain View):
<View style={styles.card}>
  <Text style={styles.cardEmoji}>💬</Text>
  <Text style={styles.cardTitle}>AI Practice</Text>
  <Text style={styles.cardSub}>Coming Day 5</Text>
</View>

// After (navigates to Chat):
<TouchableOpacity
  style={styles.card}
  onPress={() => navigation.navigate('Chat')}
>
  <Text style={styles.cardEmoji}>💬</Text>
  <Text style={styles.cardTitle}>AI Practice</Text>
  <Text style={styles.cardSub}>Tap to practice</Text>
</TouchableOpacity>
```

---

## Step 10 — Update App.tsx Navigation

In `frontend/App.tsx`, add one import and one screen:

```typescript
// Add import:
import ChatScreen from './screens/ChatScreen';

// Add screen to navigator:
<Stack.Navigator
  initialRouteName={initialRoute}
  screenOptions={{ headerShown: false }}
>
  <Stack.Screen name="Welcome" component={WelcomeScreen} />
  <Stack.Screen name="Register" component={RegisterScreen} />
  <Stack.Screen name="Login" component={LoginScreen} />
  <Stack.Screen name="Home" component={HomeScreen} />
  <Stack.Screen name="Vocabulary" component={VocabularyScreen} />
  <Stack.Screen name="Translator" component={TranslatorScreen} />
  <Stack.Screen name="Chat" component={ChatScreen} />    {/* ← NEW */}
</Stack.Navigator>
```

---

## Step 11 — Run the Full MVP

**Terminal 1 — Backend:**
```bash
cd backend
npm run dev
```

Expect to see:
```
hiSwara backend is running on http://localhost:5000
connection is establish
```

**Terminal 2 — Frontend:**
```bash
cd frontend
npx expo start --web
```

Open browser → `http://localhost:8081`

---

## Step 12 — Full MVP End-to-End Test

### Complete Test Flow (do all of these):

**Flow 1: Register → Home**
1. Open app → Welcome screen
2. Tap "Get Started" → Register screen
3. Enter: Name, Email, Password → tap "Create Account"
4. Home screen shows with your name

**Flow 2: Vocabulary**
1. Home → tap "Daily Word"
2. Word of the day shows (Confidence / आत्मविश्वास)
3. Tap "Mark as Learned"
4. Button turns green ✅
5. Go back → tap "Daily Word" again → still shows ✅ (from DB)

**Flow 3: Translator (Marathi → English)**
1. Home → tap "Translate"
2. Type `नमस्कार` → tap Translate
3. Result: "Hello / Good morning" with category badge
4. Tap "Practice this sentence" → Chat screen opens with phrase pre-loaded

**Flow 4: Translator (English → Marathi)**
1. Tap the ⇄ button → direction flips
2. Type `Confidence` → tap Translate
3. Result: "आत्मविश्वास"

**Flow 5: AI Chat from Home**
1. Go back to Home → tap "AI Practice"
2. Chat screen opens with welcome message
3. Type: `Hello, my name is Kishor` → Send
4. See AI response about self-introduction
5. Type: `She don't know the answer` → Send
6. See grammar correction about "doesn't"
7. Type: `I want to have more confidence` → Send
8. See vocabulary response about Confidence

**Flow 6: Chat from Translator**
1. Go to Translator → type `मला मदत करा` → Translate
2. Result: "Please help me"
3. Tap "Practice this sentence"
4. Chat opens with pre-filled: `Can you help me practice: "Please help me"?`
5. Send → see practice response

**Flow 7: Logout and Login**
1. Go back to Home → tap Logout
2. Welcome screen shows
3. Tap Login → enter email/password
4. Home screen shows again (token restored from storage)

---

## Potential Bugs & Fixes (Day 5)

| Bug | Cause | Fix |
|-----|-------|-----|
| `relation chat_sessions does not exist` | Tables not created | Run CREATE TABLE in pgAdmin |
| `403 Session not found or unauthorized` | Session belongs to different user | Login as correct user, create new session |
| Welcome message shows twice | useEffect runs twice in dev mode | Normal in React Strict Mode — won't happen in production |
| Keyboard covers input | Missing KeyboardAvoidingView | Make sure KAV wraps the entire screen |
| FlatList doesn't scroll to bottom | ref not attached | Check `ref={flatListRef}` on FlatList |
| Grammar correction not triggering | Regex not matching input | Log `lower` in console, check the regex pattern |
| `parseInt` returns NaN | Non-numeric route param | `isNaN(sessionId)` check handles this |
| Practice text not pre-filling | route.params is undefined | Check `|| {}` fallback on route.params |
| AI same response every time | Only one item in response array | The `pick()` function uses Math.random() — should vary |

---

## MVP 1 — Complete Feature Checklist

### Authentication ✅
- [ ] Register (name, email, password) → JWT token
- [ ] Login → JWT token
- [ ] Token stored in AsyncStorage (stays logged in)
- [ ] Logout → token cleared → back to Welcome

### Vocabulary ✅
- [ ] Daily word with Marathi meaning + example sentence + pronunciation
- [ ] Mark as Learned → saves to DB → persists
- [ ] already_learned flag returns correctly on revisit

### Translator ✅
- [ ] Marathi → English lookup (case-insensitive)
- [ ] English → Marathi lookup (direction toggle)
- [ ] User history saved
- [ ] Not-found message when phrase not in library
- [ ] "Practice this sentence" → opens Chat with text

### AI Chat Tutor ✅
- [ ] Session created on first open
- [ ] Messages saved to DB (both user and AI)
- [ ] Grammar corrections working
- [ ] Vocabulary word responses working
- [ ] Marathi text detection working
- [ ] Practice mode from Translator working
- [ ] Keyboard-aware input (doesn't get covered)
- [ ] Auto-scroll to latest message

---

## TypeScript + React Concepts Summary (Day 5)

| Concept | What it is | Used for |
|---------|-----------|---------|
| `interface Message {}` | Defines object shape | Type safety for message objects |
| `useState<Message[]>([])` | Typed array state | TypeScript knows messages are Message type |
| `useRef<FlatList>(null)` | Typed ref | TypeScript knows ref holds a FlatList |
| `union type 'user' \| 'assistant'` | Restricts values | Prevents invalid role values |
| `route.params || {}` | Safe fallback | Prevents crash if no params passed |
| `parseInt(str, 10)` | String → number | Route params always come as strings |
| `prev => [...prev, item]` | Functional state update | Safe immutable array append |
| `item.id.toString()` | Number → string | FlatList keyExtractor needs string |
| `Platform.OS` | Detect platform | iOS vs Android behavior difference |
| `flatListRef.current?.scrollToEnd()` | Optional chaining `?.` | Safe call if ref is null |

---

## Node.js + Express Concepts Summary (Day 5)

| Concept | What it is | Laravel equivalent |
|---------|-----------|-------------------|
| `req.params.id` | URL route param | `$request->route('id')` |
| `parseInt(req.params.id, 10)` | Parse string param | `(int) $request->route('id')` |
| `generateResponse()` in utils/ | Pure business logic | Service class method |
| Strategy pattern | Swap aiEngine in MVP 2 | Swap implementation behind same interface |
| `UPDATE ... SET updated_at = NOW()` | Manual timestamp update | Eloquent `touch()` |
| `COUNT(m.id)` with GROUP BY | Aggregate with join | `withCount()` in Eloquent |
| `role IN ('user','assistant')` CHECK | DB-level validation | Eloquent `$casts` + migration checks |

---

## What's Left for MVP 2

The app is DONE for MVP 1. These are the upgrades for MVP 2:

| Feature | MVP 1 | MVP 2 |
|---------|-------|-------|
| AI Chat | Keyword matching | Real Claude/LLM API (Python module) |
| Translator | Static phrase library | LLM translation (any phrase) |
| Vocabulary | Pre-seeded words | LLM generates daily word based on user level |
| Progress | Day 5 not built | Full progress screen with charts |
| Auth | JWT (basic) | Refresh tokens, social login |
| Backend language | Node.js + Express | Same (Node stays) + Python for AI module |

---

## Day 5 Checklist

- [ ] Step 1  — Create `chat_sessions` and `chat_messages` tables
- [ ] Step 2  — Create `src/utils/aiEngine.ts`
- [ ] Step 3  — Create `src/routes/chat.ts`
- [ ] Step 4  — Create `src/controllers/chatController.ts`
- [ ] Step 5  — Update `src/index.ts` — add chat routes
- [ ] Step 6  — Test all 4 chat endpoints in Postman
- [ ] Step 7  — Create `screens/ChatScreen.tsx`
- [ ] Step 8  — Update `TranslatorScreen.tsx` — Practice button navigates with params
- [ ] Step 9  — Update `HomeScreen.tsx` — AI Practice card navigates to Chat
- [ ] Step 10 — Update `App.tsx` — add Chat to navigator
- [ ] Step 11 — Run backend + frontend
- [ ] Step 12 — Complete all 7 test flows end-to-end

---

## hiSwara MVP 1 — SHIPPED 🚀

```
Day 1: Setup    → Backend running, DB connected, Expo running
Day 2: Auth     → Register, Login, JWT, navigation
Day 3: Vocab    → Daily word, Marathi meaning, Mark as Learned
Day 4: Translate → Marathi ↔ English, history saved
Day 5: AI Chat  → Chat tutor, grammar corrections, practice mode

TOTAL: 5 days. Full-stack app. Node.js + PostgreSQL + React Native.
       Built from scratch. Shipped on deadline.

THAELON — hiSwara MVP 1 ✅
```
