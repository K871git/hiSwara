# hiSwara — MVP 1 Plan
**Deadline:** December 5, 2026  
**Start Date:** November 30, 2026  
**Platform:** Expo Web (Chrome browser) + Node.js + Express + PostgreSQL  
**Status:** IN PROGRESS

---

## Realistic Scope Decision

Since we are on Expo Web (browser), voice/microphone features will NOT work reliably.  
AI Speaking Practice for MVP 1 = **text-based chat with AI tutor** (not voice).  
Voice will come in MVP 2 when we move to Android emulator/device.

---

## MVP 1 Features (Confirmed Scope)

| # | Feature | Type | Priority |
|---|---------|------|----------|
| 1 | Project Setup (Frontend + Backend) | Infrastructure | MUST |
| 2 | User Registration & Login | Auth | MUST |
| 3 | Daily Vocabulary | Learning | MUST |
| 4 | Marathi-English Translator | Learning | MUST |
| 5 | AI Text Practice (chat-based tutor) | AI | MUST |
| 6 | Basic Progress Tracking | Dashboard | SHOULD |

---

## Day-by-Day Plan

### Day 1 — Nov 30 (Today) — PROJECT SETUP
**Goal:** Both servers running, connected, hello world end-to-end.

- [ ] Initialize Expo project (frontend/) ✅ Done
- [ ] Initialize Node.js + Express project (backend/)
- [ ] Connect Express to PostgreSQL
- [ ] Create base folder structure for all modules
- [ ] Test: API call from browser Expo app to Express → response shown on screen
- [ ] Commit working setup

**End of day check:** Browser shows data fetched from Express API.

---

### Day 2 — Dec 1 — AUTHENTICATION
**Goal:** User can register and login. JWT token stored. Protected routes work.

**Backend:**
- [ ] User table in PostgreSQL (id, name, email, password_hash, native_language, created_at)
- [ ] POST /auth/register
- [ ] POST /auth/login → returns JWT token
- [ ] Auth middleware (token verification)

**Frontend:**
- [ ] Welcome / Splash screen
- [ ] Register screen
- [ ] Login screen
- [ ] Store JWT token (AsyncStorage)
- [ ] Navigate to Home after login

**End of day check:** Register → Login → reach Home screen.

---

### Day 3 — Dec 2 — DAILY VOCABULARY
**Goal:** User sees today's word with Marathi meaning, example, can mark as learned.

**Backend:**
- [ ] Vocabulary table (id, word, marathi_meaning, example_sentence, pronunciation_hint, date)
- [ ] GET /vocabulary/today → returns today's word
- [ ] POST /vocabulary/learned → marks word as learned for user
- [ ] GET /vocabulary/history → past words

**AI_LLM:**
- [ ] LLM prompt to generate vocabulary entry (word + marathi meaning + example)
- [ ] Seed 5 days of vocabulary to start

**Frontend:**
- [ ] Vocabulary screen — word card UI
- [ ] Marathi meaning display
- [ ] Example sentence
- [ ] "Mark as Learned" button
- [ ] Simple past words list

**End of day check:** Open app → see today's word → mark as learned.

---

### Day 4 — Dec 3 — MARATHI-ENGLISH TRANSLATOR
**Goal:** User types Marathi or English, gets translation + simple explanation.

**Backend:**
- [ ] POST /translate → { text, direction: "mr-en" | "en-mr" } → returns translation + explanation
- [ ] Translation history table (optional for MVP)

**AI_LLM:**
- [ ] Translation prompt (Marathi ↔ English)
- [ ] Include: natural alternatives + one sentence grammar note

**Frontend:**
- [ ] Translator screen — text input area
- [ ] Language toggle (Marathi → English / English → Marathi)
- [ ] Translation result display
- [ ] Grammar note display (simple)
- [ ] "Practice this sentence" button (links to AI Practice)

**End of day check:** Type Marathi sentence → get English translation + note.

---

### Day 5 — Dec 4 — AI TEXT PRACTICE (Chat Tutor)
**Goal:** User chats with AI tutor in English, gets corrections and encouragement.

**Backend:**
- [ ] POST /practice/chat → { message, conversation_history } → AI response + corrections
- [ ] Store conversation sessions

**AI_LLM:**
- [ ] AI Tutor system prompt (supportive, Marathi-aware, corrects gently)
- [ ] Extract corrections from response in structured format
- [ ] Scenario selection (introduce yourself, order food, etc.)

**Frontend:**
- [ ] Chat screen UI (messages left/right)
- [ ] Scenario selector (dropdown — 5 scenarios)
- [ ] Show AI corrections highlighted separately
- [ ] Send message input

**End of day check:** Select scenario → chat with AI → see gentle corrections.

---

### Day 6 — Dec 5 — POLISH + PROGRESS + SUBMIT
**Goal:** Everything connected, basic progress visible, app presentable.

**Backend:**
- [ ] GET /progress/summary → words learned count, practice sessions count
- [ ] Home screen API endpoint

**Frontend:**
- [ ] Home/Dashboard screen (welcome + quick stats)
- [ ] Bottom navigation (Home, Vocabulary, Translate, Practice)
- [ ] Bug fixes from Days 2-5
- [ ] Basic error handling (no blank screens)

**End of day check:** Full flow from Login → Home → all 3 features working.

---

## Important Constraints

1. **No voice in MVP 1** — Expo Web does not support mic reliably. Text only.
2. **LLM provider** — Must decide before Day 3 (OpenAI / Gemini / Claude API). Needs API key.
3. **Ask before schema changes** — Any database table change must be discussed first.
4. **No overengineering** — Keep it working and simple. Fancy later.

---

## Tech Decisions (Confirmed)

| Layer | Choice | Reason |
|-------|--------|--------|
| Frontend | Expo (React Native Web) | Fast dev, browser preview |
| Backend | Node.js + Express + TypeScript | Already installed, npm works, same language as frontend |
| Database | PostgreSQL (pg package) | Already installed |
| Auth | JWT (jsonwebtoken) | Simple, stateless |
| Validation | Zod | TypeScript-first, replaces Pydantic |
| LLM | TBD — MVP 2 | Python used only here for AI_LLM module |
| Styling | NativeWind or StyleSheet | TBD |

---

## Daily Commit Rule

Every day must end with a working commit.  
No dead code committed. No half-broken features pushed.

---

## Open Questions (Must Answer Before Starting)

1. Which LLM provider? (OpenAI / Gemini / Claude API) — need API key
2. App name in Expo — `hiSwaraApp` or other?
3. Any specific UI style preference? (colors, font feel)

