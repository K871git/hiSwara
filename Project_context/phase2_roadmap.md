# hiSwara — Phase 2 Full Roadmap
**THAELON | Post-MVP Plan**
**Phase 1 Status: Launched & Testing**
**Phase 2 Target: Mini Duolingo for Marathi Speakers**

---

## WHERE WE ARE (Phase 1 Complete)

```
✅ Auth           — Register / Login (JWT + bcrypt)
✅ Word of Day     — Daily vocabulary push
✅ Vocabulary      — Learn + mark learned (many-to-many)
✅ Translator      — Marathi ↔ English phrase library
✅ AI Chat Tutor   — Keyword-based grammar correction (MVP 1 engine)
✅ Backend         — Node.js + Express + TypeScript + PostgreSQL
✅ Frontend        — Expo React Native (5 screens)
```

---

## PHASE 2 — BIG PICTURE

```
Phase 2A  Month 1   Content Expansion      More grammar, more sentences, more phrases
Phase 2B  Month 2   Gamification Core      XP, streaks, badges, leaderboard
Phase 2C  Month 3   Voice Learning         TTS pronunciation + STT speaking practice
Phase 2D  Month 4   AI Upgrade             Replace keyword engine with real LLM API
Phase 2E  Month 5   Duolingo-style Lessons Lesson paths, quiz modes, hearts system
Phase 2F  Month 6   Design Polish + Launch Animations, dark mode, mascot, app store
```

---

## PHASE 2A — CONTENT EXPANSION (Month 1)

### What to build
- **Grammar lessons** — structured rules (tenses, articles, prepositions)
- **Sentence bank** — 500+ common sentences (Marathi → English)
- **More translator phrases** — from 29 phrases → 500+ across 15 categories
- **Pronunciation hints** — IPA + Marathi-friendly phonetic spelling

### Why
Phase 1 has vocabulary words but no grammar rules or sentence practice.
Users learn words but can't form sentences. This gap kills retention.

### New DB tables

```sql
-- Grammar lessons (structured content)
CREATE TABLE grammar_lessons (
  id          SERIAL PRIMARY KEY,
  title       VARCHAR(200) NOT NULL,            -- "Using 'a' vs 'the'"
  category    VARCHAR(100) NOT NULL,            -- tense, article, preposition, etc.
  rule        TEXT NOT NULL,                   -- the grammar rule explained in Marathi
  example_en  TEXT NOT NULL,                   -- English example sentence
  example_mr  TEXT NOT NULL,                   -- Marathi translation
  common_mistake TEXT,                         -- mistake Marathi speakers make
  difficulty  VARCHAR(20) DEFAULT 'beginner',  -- beginner / intermediate / advanced
  order_no    INT DEFAULT 0,                   -- display order within category
  created_at  TIMESTAMP DEFAULT NOW()
);

-- User grammar progress
CREATE TABLE user_grammar (
  id          SERIAL PRIMARY KEY,
  user_id     INT REFERENCES users(id) ON DELETE CASCADE,
  lesson_id   INT REFERENCES grammar_lessons(id) ON DELETE CASCADE,
  completed   BOOLEAN DEFAULT false,
  score       INT DEFAULT 0,                  -- 0-100 quiz score
  completed_at TIMESTAMP,
  UNIQUE(user_id, lesson_id)
);

-- Sentence practice bank
CREATE TABLE sentences (
  id              SERIAL PRIMARY KEY,
  marathi_text    TEXT NOT NULL,
  english_text    TEXT NOT NULL,
  category        VARCHAR(100),              -- daily, work, travel, formal, casual
  difficulty      VARCHAR(20) DEFAULT 'beginner',
  audio_hint      VARCHAR(500),             -- pronunciation hint text
  created_at      TIMESTAMP DEFAULT NOW()
);

-- User sentence practice
CREATE TABLE user_sentences (
  id          SERIAL PRIMARY KEY,
  user_id     INT REFERENCES users(id) ON DELETE CASCADE,
  sentence_id INT REFERENCES sentences(id) ON DELETE CASCADE,
  practiced   BOOLEAN DEFAULT false,
  practiced_at TIMESTAMP,
  UNIQUE(user_id, sentence_id)
);
```

### New API routes

```
GET  /grammar              → list all grammar categories
GET  /grammar/:category    → lessons in a category
POST /grammar/:id/complete → mark lesson complete
GET  /sentences/practice   → get random sentences to practice
POST /sentences/:id/done   → mark sentence as practiced
```

### New screens

```
GrammarListScreen   — categories: Tense / Article / Preposition / Verb
GrammarLessonScreen — rule + examples + common mistake card + quiz
SentenceScreen      — swipe cards with Marathi sentence → reveal English
```

### Key tech (no new libraries needed)
- Same Express + PostgreSQL pattern as Phase 1
- Seed script for 500+ sentences and 50+ grammar lessons
- Same React Native components (Card, Button, FlatList)

---

## PHASE 2B — GAMIFICATION CORE (Month 2)

### What to build
- **XP Points** — earn points for every learning action
- **Daily Streak** — consecutive days active (Duolingo core mechanic)
- **Badges / Achievements** — unlock for milestones
- **Leaderboard** — weekly ranking among users
- **Level system** — Beginner → Learner → Speaker → Fluent → Master

### Why
Gamification is the #1 retention driver for language apps.
Duolingo's streak system is responsible for 80% of its daily active user rate.

### XP Point system

```
Action                        XP Earned
─────────────────────────────────────────
Learn a vocabulary word        +10 XP
Complete a grammar lesson      +20 XP
Practice a sentence            +5 XP
Translate a phrase             +3 XP
Chat with AI tutor             +2 XP per message
Daily login                    +15 XP
Maintain 7-day streak          +50 XP bonus
Complete a full lesson set     +100 XP
Get quiz score 100%            +25 XP bonus
```

### Level thresholds

```
Level         XP Required    Title
──────────────────────────────────────
1  Beginner   0              नवशिक्या (Navshikya)
2  Learner    500            शिकणारा (Shiknaara)
3  Explorer   1500           अभ्यासक (Abhyasak)
4  Speaker    3500           बोलणारा (Bolnaara)
5  Advanced   7000           प्रगत (Pragat)
6  Fluent     12000          प्रवाही (Pravahi)
7  Master     20000          निपुण (Nipun)
```

### New DB tables

```sql
-- User XP and level (single row per user, UPSERT pattern)
CREATE TABLE user_progress (
  id              SERIAL PRIMARY KEY,
  user_id         INT REFERENCES users(id) ON DELETE CASCADE UNIQUE,
  total_xp        INT DEFAULT 0,
  current_level   INT DEFAULT 1,
  current_streak  INT DEFAULT 0,
  longest_streak  INT DEFAULT 0,
  last_active_date DATE,
  updated_at      TIMESTAMP DEFAULT NOW()
);

-- Badges master list
CREATE TABLE badges (
  id          SERIAL PRIMARY KEY,
  name        VARCHAR(100) NOT NULL,          -- "First Word"
  name_mr     VARCHAR(100),                   -- Marathi badge name
  description TEXT NOT NULL,
  icon        VARCHAR(50) NOT NULL,           -- emoji or icon key
  condition   VARCHAR(100) NOT NULL,          -- "words_learned >= 1"
  xp_reward   INT DEFAULT 0,
  created_at  TIMESTAMP DEFAULT NOW()
);

-- User earned badges
CREATE TABLE user_badges (
  id          SERIAL PRIMARY KEY,
  user_id     INT REFERENCES users(id) ON DELETE CASCADE,
  badge_id    INT REFERENCES badges(id) ON DELETE CASCADE,
  earned_at   TIMESTAMP DEFAULT NOW(),
  UNIQUE(user_id, badge_id)
);

-- XP transaction log (audit trail)
CREATE TABLE xp_events (
  id          SERIAL PRIMARY KEY,
  user_id     INT REFERENCES users(id) ON DELETE CASCADE,
  action      VARCHAR(100) NOT NULL,          -- 'learn_word', 'complete_lesson', etc.
  xp_earned   INT NOT NULL,
  created_at  TIMESTAMP DEFAULT NOW()
);
```

### Badge seed data

```sql
INSERT INTO badges (name, description, icon, condition, xp_reward) VALUES
  ('First Word',     'Learned your first English word',         '🌱', 'words_learned >= 1',    50),
  ('Vocabulary 10',  'Learned 10 English words',                '📚', 'words_learned >= 10',   100),
  ('Vocabulary 50',  'Learned 50 English words',                '🎓', 'words_learned >= 50',   250),
  ('Grammar Start',  'Completed first grammar lesson',          '✏️', 'lessons_done >= 1',     50),
  ('Streak 3',       'Active 3 days in a row',                  '🔥', 'current_streak >= 3',   75),
  ('Streak 7',       'Active 7 days in a row',                  '⚡', 'current_streak >= 7',   150),
  ('Streak 30',      'Active 30 days in a row',                 '💎', 'current_streak >= 30',  500),
  ('Chatterbox',     'Sent 50 messages to the AI tutor',        '💬', 'messages_sent >= 50',   100),
  ('Translator',     'Translated 25 phrases',                   '🔄', 'translations >= 25',    100),
  ('Level 3',        'Reached Explorer level',                  '🗺️', 'level >= 3',           200),
  ('Perfectionist',  'Got 100% score on a quiz',                '⭐', 'perfect_quiz >= 1',    100),
  ('Dedicated',      'Used hiSwara for 30 total days',          '🏆', 'total_days >= 30',     300);
```

### New API routes

```
GET  /progress             → get user XP, level, streak, badges
POST /progress/xp          → award XP (internal middleware, called after each action)
GET  /badges               → all badges (earned + locked)
GET  /leaderboard          → top 10 users by XP this week
GET  /leaderboard/friends  → friends leaderboard (Phase 3)
```

### New screens

```
ProfileScreen    — XP bar, level, streak count, earned badges grid
BadgesScreen     — all badges, locked ones shown as grey
LeaderboardScreen — weekly top 10, user's own rank highlighted
```

### Key implementation note — Streak logic

```typescript
// In progressController.ts
// Run this every time user does ANY learning action
async function updateStreak(userId: number) {
  const today = new Date().toISOString().split('T')[0];  // YYYY-MM-DD
  const result = await db.query(
    'SELECT last_active_date, current_streak FROM user_progress WHERE user_id = $1',
    [userId]
  );
  const row = result.rows[0];
  const lastDate = row?.last_active_date?.toISOString().split('T')[0];

  if (lastDate === today) return;    // already active today

  const yesterday = new Date();
  yesterday.setDate(yesterday.getDate() - 1);
  const yesterdayStr = yesterday.toISOString().split('T')[0];

  const newStreak = lastDate === yesterdayStr
    ? (row.current_streak || 0) + 1    // consecutive day
    : 1;                               // streak broken, restart

  await db.query(`
    INSERT INTO user_progress (user_id, current_streak, last_active_date, updated_at)
    VALUES ($1, $2, $3, NOW())
    ON CONFLICT (user_id) DO UPDATE SET
      current_streak  = $2,
      longest_streak  = GREATEST(user_progress.longest_streak, $2),
      last_active_date = $3,
      updated_at      = NOW()
  `, [userId, newStreak, today]);
}
```

---

## PHASE 2C — VOICE LEARNING (Month 3)

### What to build
- **Text-to-Speech (TTS)** — hear words and sentences spoken aloud
- **Speech-to-Text (STT)** — user speaks, app checks pronunciation
- **Listen & Repeat** — hear → try → compare
- **Pronunciation score** — simple similarity check (not perfect, but motivating)

### Why
Marathi speakers struggle with English pronunciation.
Hearing correct pronunciation + practicing speaking is 10× more effective than reading alone.

### Libraries needed (Expo)

```bash
# In frontend directory:
npx expo install expo-speech           # TTS — read text aloud (FREE, no API)
npx expo install expo-av               # Audio recording for STT
# OR for better STT:
npm install @react-native-voice/voice  # STT — convert speech to text
```

### expo-speech (TTS) — Zero API cost

```typescript
import * as Speech from 'expo-speech';

// In VocabularyScreen.tsx — add speaker button
const speakWord = (word: string) => {
  Speech.speak(word, {
    language: 'en-US',
    pitch: 1.0,
    rate: 0.8,     // slightly slower for learning
  });
};

const speakMarathi = (text: string) => {
  Speech.speak(text, {
    language: 'mr-IN',   // Marathi voice (Android supports, iOS may not)
    pitch: 1.0,
    rate: 0.8,
  });
};

// Usage:
<TouchableOpacity onPress={() => speakWord(word.word)}>
  <Text>🔊</Text>
</TouchableOpacity>
```

### STT Pronunciation Practice Flow

```
1. User taps "Practice Speaking"
2. App shows the word/sentence
3. App says it aloud (TTS)
4. User taps mic and speaks
5. STT converts to text
6. App compares: spoken text vs expected text
7. Show score: "Great! 90% match" or "Try again"
```

### New screens

```
PronunciationScreen   — TTS + mic + comparison + score
ListenPracticeScreen  — hear sentence → answer quiz (which sentence did you hear?)
SpeakingScreen        — speak the sentence shown → score
```

### New DB additions

```sql
-- Track pronunciation practice
CREATE TABLE pronunciation_sessions (
  id              SERIAL PRIMARY KEY,
  user_id         INT REFERENCES users(id) ON DELETE CASCADE,
  content_type    VARCHAR(50),    -- 'word', 'sentence', 'grammar'
  content_id      INT,
  spoken_text     TEXT,           -- what the STT heard
  expected_text   TEXT,           -- what they should have said
  similarity_score NUMERIC(5,2),  -- 0.00 to 100.00
  created_at      TIMESTAMP DEFAULT NOW()
);
```

---

## PHASE 2D — AI UPGRADE / LLM INTEGRATION (Month 4)

### What to build
- Replace `aiEngine.ts` keyword engine with real LLM API
- Personalized learning path based on user history
- Context-aware conversation (AI remembers last 10 messages)
- Grammar correction with detailed explanation
- Adaptive difficulty based on user level

### Strategy Pattern (from Phase 1) makes this easy

```typescript
// backend/src/utils/aiEngine.ts  ← just swap this file
// Phase 1: keyword-based
// Phase 2: LLM API call

// New aiEngine.ts for Phase 2:
import Groq from 'groq-sdk';   // OR: openai, anthropic, gemini

const client = new Groq({ apiKey: process.env.GROQ_API_KEY });

export async function generateResponse(
  message: string,
  history: { role: string; content: string }[],
  userLevel: string
): Promise<string> {
  const systemPrompt = `
    You are hiSwara, an English learning assistant for Marathi speakers.
    User level: ${userLevel}.
    Rules:
    - Correct grammar mistakes gently, explain the rule in simple terms
    - Use simple English appropriate for ${userLevel} level
    - If user writes in Marathi, respond in both Marathi and English
    - Keep responses short (2-3 sentences max)
    - Be encouraging and positive
    - Focus on practical, conversational English
  `;

  const response = await client.chat.completions.create({
    model: 'llama3-8b-8192',   // Groq free tier — fast
    messages: [
      { role: 'system', content: systemPrompt },
      ...history.slice(-10),   // last 10 messages for context
      { role: 'user', content: message }
    ],
    max_tokens: 200,
    temperature: 0.7,
  });

  return response.choices[0].message.content || 'Please try again.';
}
```

### LLM options comparison (choose based on network access)

```
Provider    Model               Free Tier       Speed    Quality
──────────────────────────────────────────────────────────────────
Groq        llama3-8b-8192      Yes (generous)  ~200ms   Great for chat
Google      Gemini 1.5 Flash    Yes (1M tokens) ~300ms   Excellent
OpenAI      GPT-4o-mini         No ($0.15/1M)   ~400ms   Best quality
Anthropic   Claude Haiku        No ($0.25/1M)   ~300ms   Best safety
Ollama      Llama3 (local)      Yes (self-host) varies   For offline
```

**Recommendation for hiSwara:** Start with **Groq (free)** → upgrade to Gemini or GPT-4o-mini when paying users come.

### New env variables

```env
# Phase 2 additions to .env
GROQ_API_KEY=gsk_...
GEMINI_API_KEY=AIza...
LLM_PROVIDER=groq           # swap to 'gemini' or 'openai' without code change
LLM_MODEL=llama3-8b-8192
```

### DB change — store chat history for context

```sql
-- Already have chat_messages from Phase 1
-- Just fetch last 10 when calling LLM
SELECT role, content
FROM chat_messages
WHERE session_id = $1
ORDER BY created_at DESC
LIMIT 10;
-- Then reverse array in app code for chronological order
```

---

## PHASE 2E — MINI DUOLINGO EXPERIENCE (Month 5)

### What to build
- **Lesson paths** — structured curriculum (not random)
- **5 quiz types** — multiple choice, fill blank, match, listen, speak
- **Hearts system** — lose hearts for wrong answers (urgency)
- **Daily goal** — set daily XP target (Duolingo: 10/20/30/50 XP)
- **Lesson tree** — visual progress map showing completed lessons
- **Review mode** — spaced repetition for forgotten words

### Quiz types

```
Type 1: Multiple Choice
  "What does 'Confidence' mean?"
  (A) आत्मविश्वास ✅  (B) भीती  (C) शांती  (D) आनंद

Type 2: Fill in the Blank
  "She ___ not go to the market." (doesn't / don't / isn't / aren't)

Type 3: Word Match
  Connect: Good ─── वाईट   Bad ─── चांगले  (scrambled, drag to match)

Type 4: Listen & Choose
  [🔊 plays audio]  "Which sentence did you hear?"
  (A) She went home   (B) She went to market ✅

Type 5: Speak It
  Show: "Good morning!"  → User speaks → 90% match → ✅
```

### Hearts System

```typescript
const HEARTS_MAX = 5;
const HEARTS_REFILL_HOURS = 5;   // 1 heart every 5 hours (like Duolingo)

// DB:
ALTER TABLE user_progress ADD COLUMN hearts INT DEFAULT 5;
ALTER TABLE user_progress ADD COLUMN last_heart_refill TIMESTAMP DEFAULT NOW();

// Logic: on wrong answer → hearts -= 1
// If hearts = 0 → show "Come back in X hours" or "Watch an ad to refill"
// Scheduled job (Phase 3): refill hearts over time
```

### Spaced Repetition (SRS)

```
Words are reviewed based on when you last got them right:
  New word         → review again in 1 day
  Got it right × 1 → review in 3 days
  Got it right × 2 → review in 7 days
  Got it right × 3 → review in 14 days
  Got it right × 4 → review in 30 days (consider "mastered")

DB addition:
ALTER TABLE user_vocabulary ADD COLUMN review_date DATE DEFAULT (CURRENT_DATE + 1);
ALTER TABLE user_vocabulary ADD COLUMN repetition_count INT DEFAULT 0;
ALTER TABLE user_vocabulary ADD COLUMN ease_factor NUMERIC(4,2) DEFAULT 2.5;
```

### Lesson tree structure

```
Unit 1: Greetings & Basics
  Lesson 1 — Basic Greetings (Hello, Good morning, Goodbye)      ✅
  Lesson 2 — Numbers 1-20                                         ✅
  Lesson 3 — Colors                                               🔒

Unit 2: Daily Conversations
  Lesson 4 — Asking Questions (What, Where, When, Why)            🔒
  Lesson 5 — At the Market                                        🔒
  Lesson 6 — At the Office                                        🔒

Unit 3: Grammar Foundations
  Lesson 7 — Articles: A vs The                                   🔒
  Lesson 8 — Present Tense                                        🔒
  Lesson 9 — Past Tense                                           🔒
```

### New screens

```
LessonMapScreen     — visual tree of all lessons (like Duolingo path)
QuizScreen          — handles all 5 quiz types
HeartsDisplay       — header component showing ❤️❤️❤️💔💔
DailyGoalScreen     — set/change daily XP goal
ReviewScreen        — spaced repetition words due today
```

---

## PHASE 2F — DESIGN POLISH & APP STORE LAUNCH (Month 6)

### Design improvements

```
Current (Phase 1)    →    Phase 2 Target
─────────────────────────────────────────────────────
Basic white screens  →    Warm gradient backgrounds
No animations        →    Smooth slide/fade transitions
No mascot            →    hiSwara bird mascot (SVG)
Light mode only      →    Dark/Light mode toggle
Basic buttons        →    Animated progress bars, bounce effects
No loading states    →    Skeleton screens while fetching
No haptic feedback   →    Vibration on correct/wrong answer
```

### Animation libraries

```bash
npx expo install react-native-reanimated   # smooth animations
npx expo install expo-haptics              # vibration feedback
npx expo install lottie-react-native       # JSON animations (Lottie)
# Download free Lottie animations: lottiefiles.com
# Good ones for hiSwara: confetti, streak fire, level up
```

### Push Notifications (Retention tool)

```bash
npx expo install expo-notifications
npx expo install expo-device
```

```
Notification schedule:
  8:00 AM daily     → "🌅 आज चा Word: Persistence | Try it now!"
  7:00 PM daily     → "Don't break your streak! 🔥 You're on day 5"
  After 3 days gap  → "नमस्कार Kishor! hiSwara misses you 😊"
  After badge earn  → "🏆 You earned 'Vocabulary 10' badge!"
```

### App Store preparation

```
Google Play Store:
  - App screenshots (5 minimum)
  - Feature graphic (1024×500 banner)
  - Short description (80 chars): "Learn English through Marathi — AI powered"
  - Full description
  - Privacy policy URL (required)
  - App icon (512×512 PNG)

Apple App Store:
  - Same assets + iOS screenshots (different sizes)
  - App Review notes
  - Age rating: 4+ (educational)
```

---

## TECH STACK ADDITIONS (Phase 2 Summary)

```
Current (Phase 1)                    Phase 2 Additions
────────────────────────────────────────────────────────────────
Node.js + Express + TypeScript   ──  same (no change)
PostgreSQL                       ──  same + 6 new tables
Expo React Native                ──  same + new screens
JWT + bcrypt                     ──  same (no change)
                                     + expo-speech       (TTS)
                                     + @react-native-voice/voice (STT)
                                     + react-native-reanimated  (animations)
                                     + expo-notifications        (push)
                                     + expo-haptics              (vibration)
                                     + Groq SDK / OpenAI SDK     (real AI)
                                     + node-cron                 (scheduled jobs)
```

---

## BACKEND: NEW JOBS & SERVICES (Phase 2)

### Scheduled jobs (node-cron)

```typescript
// backend/src/jobs/scheduler.ts
import cron from 'node-cron';

// Every midnight: check streaks and award streak badges
cron.schedule('0 0 * * *', async () => {
  await checkAndUpdateStreaks();
  await awardBadges();
});

// Every morning 8am: send Word of Day push notification
cron.schedule('0 8 * * *', async () => {
  await sendDailyWordNotification();
});
```

---

## PHASE 2 — NEW TABLE SUMMARY

```
Table                 Purpose                            Phase
──────────────────────────────────────────────────────────────
grammar_lessons       Structured grammar content         2A
user_grammar          User grammar progress              2A
sentences             500+ sentence bank                 2A
user_sentences        Sentence practice tracking         2A
user_progress         XP, level, streak (expanded)       2B (already in Day 6 schema)
badges                Badge definitions                  2B
user_badges           Earned badges                      2B
xp_events             XP transaction log                 2B
pronunciation_sessions Voice practice records           2C
```

---

## RECOMMENDED LEARNING PATH (For You — The Developer)

```
Month 1 (Content work)
  → Seed scripts (lots of INSERT statements — good SQL practice)
  → REST API patterns you already know from Phase 1

Month 2 (Gamification)
  → PostgreSQL UPSERT (ON CONFLICT) — you learned this
  → Date arithmetic for streak logic — in pgsql_mysql_practicalapproach.sql

Month 3 (Voice)
  → expo-speech: 10 min to set up, zero API cost
  → expo-av for recording: new but well-documented

Month 4 (AI)
  → Groq SDK: same as fetch() with cleaner API
  → Prompt engineering: most important skill, no code

Month 5 (Duolingo UX)
  → React Native FlatList + animations
  → State machines for quiz flow (useReducer)

Month 6 (App Store)
  → Expo EAS Build: `eas build --platform android`
  → One command builds APK/AAB for Play Store
```

---

## PHASE 2 PRIORITY ORDER (What to do FIRST)

```
Priority 1  Grammar lessons + sentence bank  — users need MORE content ASAP
Priority 2  Streak system                    — biggest retention impact, simple to build
Priority 3  TTS (expo-speech)                — zero cost, 1 day to add, huge value
Priority 4  XP + Badges                     — motivation layer, users love it
Priority 5  Real LLM AI                     — quality jump, needs API access
Priority 6  Quiz modes                      — more engaging than current flashcards
Priority 7  Design polish                   — animations, dark mode
Priority 8  App Store launch                — happens after all above is stable
```

---

## MVP 1 → MVP 2 → MVP 3 VISION

```
MVP 1 (Done ✅)
  Marathi speakers can register, learn words, translate, chat with AI
  5 features, keyword AI, 29 phrases, basic design

MVP 2 (Phase 2 — This plan)
  Marathi speakers can follow a structured learning path
  Real AI, voice, gamification, 500+ sentences, Mini Duolingo feel

MVP 3 (Phase 3 — Future)
  Social features (study with friends)
  Multiple Indian languages (Hindi, Gujarati, Telugu)
  Live tutors marketplace
  School/corporate licensing (B2B revenue)
  Offline mode (downloaded lessons)
  Wearable app (practice with Apple Watch / WearOS)
```

---

*THAELON | hiSwara | Phase 2 Roadmap*
*Current Date: December 2026 | MVP 1 Launched*
