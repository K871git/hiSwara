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

## Step 1 — Create Database Tables

Open pgAdmin → Query Tool → run this:

```sql
-- Vocabulary table: stores daily words
CREATE TABLE vocabulary (
  id SERIAL PRIMARY KEY,
  word VARCHAR(100) NOT NULL,
  marathi_meaning VARCHAR(255) NOT NULL,
  example_sentence TEXT NOT NULL,
  pronunciation_hint VARCHAR(255),
  date DATE UNIQUE NOT NULL,
  created_at TIMESTAMP DEFAULT NOW()
);

-- User vocabulary table: tracks which words each user learned
CREATE TABLE user_vocabulary (
  id SERIAL PRIMARY KEY,
  user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
  vocabulary_id INTEGER REFERENCES vocabulary(id) ON DELETE CASCADE,
  learned_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(user_id, vocabulary_id)
);
```

**Why two tables:**
- `vocabulary` — the word itself, shared for all users
- `user_vocabulary` — tracks which user learned which word (many-to-many)

**Why `UNIQUE(user_id, vocabulary_id)`:**
Prevents user from marking same word as learned twice. DB throws error if duplicate — we handle it in controller.

Verify tables created:
```sql
\dt
```

---

## Step 2 — Seed Vocabulary Data

Still in pgAdmin, run this to insert words for the next 5 days:

```sql
INSERT INTO vocabulary (word, marathi_meaning, example_sentence, pronunciation_hint, date) VALUES
('Confidence',    'आत्मविश्वास', 'Speak with confidence in every situation.',         'kon-fi-dens',        '2026-12-02'),
('Opportunity',   'संधी',        'Every day brings a new opportunity to learn.',      'op-or-too-ni-tee',   '2026-12-03'),
('Dedication',    'समर्पण',      'Success comes with dedication and hard work.',      'ded-i-kay-shun',     '2026-12-04'),
('Achievement',   'यश',          'Your achievement inspires everyone around you.',    'a-cheev-ment',       '2026-12-05'),
('Communication', 'संवाद',       'Good communication is the key to success.',         'ko-myoo-ni-kay-shun','2026-12-06');
```

**Why pre-seeded:**
LLM integration comes in MVP 2. For now we seed manually so the feature works end-to-end.

Verify data:
```sql
SELECT * FROM vocabulary;
```

---

## Step 3 — Create Vocabulary Route

Create file `backend/src/routes/vocabulary.ts`:

```typescript
import { Router } from 'express';
import { getTodayWord, markLearned, getHistory } from '../controllers/vocabularyController';
import { authenticate } from '../middleware/auth';

const router = Router();

// All vocabulary routes are protected — user must be logged in
router.get('/today', authenticate, getTodayWord);
router.post('/learned', authenticate, markLearned);
router.get('/history', authenticate, getHistory);

export default router;
```

**Why `authenticate` on every route:**
Vocabulary is personal — we need to know which user is requesting to track their progress. No anonymous access.

---

## Step 4 — Create Vocabulary Controller

Create file `backend/src/controllers/vocabularyController.ts`:

```typescript
import { Response } from 'express';
import pool from '../db';
import { AuthRequest } from '../middleware/auth';

// GET /vocabulary/today
export const getTodayWord = async (req: AuthRequest, res: Response) => {
  try {
    const today = new Date().toISOString().split('T')[0]; // "2026-12-02"
    console.log('Fetching vocabulary for date:', today);

    const result = await pool.query(
      'SELECT * FROM vocabulary WHERE date = $1',
      [today]
    );

    if (result.rows.length === 0) {
      res.status(404).json({ message: 'No vocabulary word for today' });
      return;
    }

    const word = result.rows[0];

    // Check if this user already learned today's word
    const learnedResult = await pool.query(
      'SELECT id FROM user_vocabulary WHERE user_id = $1 AND vocabulary_id = $2',
      [req.userId, word.id]
    );

    res.json({
      ...word,
      already_learned: learnedResult.rows.length > 0,
    });
  } catch (err) {
    console.error('getTodayWord error:', err);
    res.status(500).json({ message: 'Server error' });
  }
};

// POST /vocabulary/learned
export const markLearned = async (req: AuthRequest, res: Response) => {
  const { vocabulary_id } = req.body;

  if (!vocabulary_id) {
    res.status(400).json({ message: 'vocabulary_id is required' });
    return;
  }

  try {
    // Check word exists
    const wordExists = await pool.query(
      'SELECT id FROM vocabulary WHERE id = $1',
      [vocabulary_id]
    );

    if (wordExists.rows.length === 0) {
      res.status(404).json({ message: 'Word not found' });
      return;
    }

    // Insert — ignore if already marked (UNIQUE constraint)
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

// GET /vocabulary/history
export const getHistory = async (req: AuthRequest, res: Response) => {
  try {
    const result = await pool.query(
      `SELECT v.*, uv.learned_at
       FROM vocabulary v
       JOIN user_vocabulary uv ON v.id = uv.vocabulary_id
       WHERE uv.user_id = $1
       ORDER BY uv.learned_at DESC`,
      [req.userId]
    );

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

---

## Step 5 — Update `backend/src/index.ts`

Add vocabulary routes. Your full `index.ts` should look like this:

```typescript
import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import pool from "./db";
import authRoutes from "./routes/auth";
import vocabularyRoutes from "./routes/vocabulary";

dotenv.config();

const app = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());

// Routes
app.use('/auth', authRoutes);
app.use('/vocabulary', vocabularyRoutes);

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

**First — Login to get token:**
- POST `http://localhost:5000/auth/login`
- Body:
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

**Backend done ✅ — move to frontend**

---

## Step 7 — Frontend: Vocabulary Screen

Create file `frontend/screens/VocabularyScreen.tsx`:

```typescript
import { useEffect, useState } from 'react';
import {
  View, Text, StyleSheet, TouchableOpacity,
  ActivityIndicator, Alert, ScrollView,
} from 'react-native';
import { getToken } from '../utils/storage';

export default function VocabularyScreen({ navigation }: any) {
  const [word, setWord] = useState<any>(null);
  const [loading, setLoading] = useState(true);
  const [marking, setMarking] = useState(false);

  useEffect(() => {
    fetchTodayWord();
  }, []);

  const fetchTodayWord = async () => {
    try {
      const token = await getToken();
      const res = await fetch('http://localhost:5000/vocabulary/today', {
        headers: { Authorization: `Bearer ${token}` },
      });

      const data = await res.json();

      if (!res.ok) {
        Alert.alert('Error', data.message || 'Failed to load word');
        return;
      }

      setWord(data);
    } catch (err) {
      Alert.alert('Error', 'Could not connect to server');
    } finally {
      setLoading(false);
    }
  };

  const handleMarkLearned = async () => {
    if (!word || word.already_learned) return;

    setMarking(true);
    try {
      const token = await getToken();
      const res = await fetch('http://localhost:5000/vocabulary/learned', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({ vocabulary_id: word.id }),
      });

      const data = await res.json();

      if (!res.ok) {
        Alert.alert('Error', data.message || 'Failed to mark as learned');
        return;
      }

      setWord({ ...word, already_learned: true });
    } catch (err) {
      Alert.alert('Error', 'Could not connect to server');
    } finally {
      setMarking(false);
    }
  };

  if (loading) {
    return (
      <View style={styles.centered}>
        <ActivityIndicator size="large" color="#4F46E5" />
      </View>
    );
  }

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

  return (
    <ScrollView style={styles.container} contentContainerStyle={styles.content}>
      <TouchableOpacity onPress={() => navigation.goBack()} style={styles.backBtn}>
        <Text style={styles.backText}>← Home</Text>
      </TouchableOpacity>

      <Text style={styles.label}>Word of the Day</Text>

      <View style={styles.card}>
        <Text style={styles.word}>{word.word}</Text>
        <Text style={styles.pronunciation}>🔊 {word.pronunciation_hint}</Text>

        <View style={styles.divider} />

        <Text style={styles.sectionLabel}>Marathi Meaning</Text>
        <Text style={styles.marathi}>{word.marathi_meaning}</Text>

        <View style={styles.divider} />

        <Text style={styles.sectionLabel}>Example Sentence</Text>
        <Text style={styles.example}>"{word.example_sentence}"</Text>
      </View>

      <TouchableOpacity
        style={[
          styles.learnBtn,
          word.already_learned && styles.learnedBtn,
        ]}
        onPress={handleMarkLearned}
        disabled={word.already_learned || marking}
      >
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

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#fff',
  },
  content: {
    padding: 24,
    paddingTop: 60,
  },
  centered: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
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
    backgroundColor: '#16a34a',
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

Add vocabulary button to `frontend/screens/HomeScreen.tsx`.

Find the Daily Word card and update it:

```typescript
// Replace the Daily Word card with this:
<TouchableOpacity
  style={styles.card}
  onPress={() => navigation.navigate('Vocabulary')}
>
  <Text style={styles.cardEmoji}>📖</Text>
  <Text style={styles.cardTitle}>Daily Word</Text>
  <Text style={styles.cardSub}>Tap to learn</Text>
</TouchableOpacity>
```

---

## Step 9 — Update App.tsx Navigation

Add `VocabularyScreen` to the navigator in `frontend/App.tsx`:

```typescript
import VocabularyScreen from './screens/VocabularyScreen';

// Inside Stack.Navigator add:
<Stack.Screen name="Vocabulary" component={VocabularyScreen} />
```

Full updated navigator:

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
</Stack.Navigator>
```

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

---

## Quick Debug Checklist

If something breaks, check in this order:

1. Is backend running? → `http://localhost:5000/health`
2. Is token valid? → Try login again, copy fresh token
3. Is date matching? → Run `SELECT * FROM vocabulary` in pgAdmin
4. Is the table created? → Run `\dt` in pgAdmin
5. Check terminal logs → `console.log` tells you exactly where it stopped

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
