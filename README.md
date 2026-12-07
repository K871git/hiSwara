# 🎙️ hiSwara — AI-Powered English Learning for Marathi Speakers

<div align="center">

> **"स्वरातून शिका, आत्मविश्वासाने बोला"**
> *Learn through voice, speak with confidence.*

[![License: Proprietary](https://img.shields.io/badge/License-Proprietary-red.svg)](#-license)
[![Status: MVP Live](https://img.shields.io/badge/Status-MVP%20Live%20🚀-brightgreen)](#)
[![Built with Love](https://img.shields.io/badge/Built%20with-❤️%20by%20THAELON-orange)](https://k871git.github.io/thaelon/)

**Developed with ❤️ by [THAELON](https://k871git.github.io/thaelon/)**

</div>

---

## 💡 What is hiSwara?

**hiSwara** is an AI-powered multilingual English learning platform built from the ground up for **Marathi speakers** who want to communicate confidently in English — at work, in daily life, and beyond.

Unlike generic language apps, hiSwara deeply understands the unique challenges Marathi speakers face — common grammar mistakes rooted in Marathi sentence structure, pronunciation patterns, and vocabulary gaps — and addresses every one of them directly, in a friendly and encouraging way. 🌱

**hiSwara is your personal English tutor that speaks your language.**

> 🚀 **Current Status:** MVP 1 — Launched & Live Testing in Progress

---

## ✨ Features (MVP 1)

| 🔧 Feature | 📝 Description |
|---|---|
| 🔐 **Authentication** | Secure register & login with JWT + bcrypt |
| 📖 **Word of the Day** | Daily English vocabulary with Marathi meaning & pronunciation |
| 🧠 **Vocabulary Library** | Learn, track, and review your personal word collection |
| 🔄 **Marathi ↔ English Translator** | Instant phrase translation with full history |
| 🤖 **AI Chat Tutor** | Real-time grammar correction & English practice conversations |

---

## 🗺️ Roadmap

### ✅ Phase 1 — MVP (Complete & Live!)
Auth, Word of the Day, Vocabulary, Translator, AI Chat Tutor (keyword engine)
> *Foundation laid. Users can register, learn words, translate, and chat with AI.* 🎉

### 🔨 Phase 2 — Mini Duolingo Experience (In Planning)
Grammar lessons, 500+ sentence bank, gamification (XP / Streaks / Badges),
voice learning (TTS + STT), real LLM AI upgrade, quiz modes, Duolingo-style lesson tree
> *Making learning addictive, fun, and deeply effective.* 🎮🔥

### 🌍 Phase 3 — Scale (Future Vision)
Multi-language support (Hindi, Gujarati, Telugu), social study features,
live tutor marketplace, B2B school/corporate licensing, offline mode
> *Growing hiSwara into a full language learning ecosystem.* 🚀

📋 See [phase2_roadmap.md](Project_context/phase2_roadmap.md) for the detailed Phase 2 plan.

---

## 🛠️ Tech Stack

### 🖥️ Backend
| Technology | Purpose |
|---|---|
| **Node.js** | Runtime environment |
| **Express.js** | REST API framework |
| **TypeScript** | Type-safe JavaScript |
| **PostgreSQL** | Relational database |
| **JWT + bcrypt** | Secure authentication |

**Architecture:** `Routes → Controllers → Utils → DB`
*(Clean separation of concerns — maintainable and scalable)*

### 📱 Frontend
| Technology | Purpose |
|---|---|
| **React Native (Expo)** | Cross-platform mobile app |
| **TypeScript** | Type-safe components |
| **React Navigation** | Screen navigation |
| **React Hooks** | State & lifecycle management |

### ⚙️ Infrastructure
- **Local Dev:** PostgreSQL on `localhost:5432`
- **API Style:** REST (JSON)
- **Mobile:** Android & iOS via Expo Go

---

## 📁 Project Structure

```
hiSwara/
├── 🖥️  backend/
│   └── src/
│       ├── routes/          # URL mapping (like Laravel routes/api.php)
│       ├── controllers/     # HTTP layer — req, res, DB calls
│       ├── middleware/      # Auth middleware (JWT verify)
│       ├── utils/           # Pure logic — aiEngine, helpers
│       └── db/              # PostgreSQL connection pool
│
├── 📱  frontend/
│   └── screens/
│       ├── HomeScreen.tsx           # Word of the Day
│       ├── VocabularyScreen.tsx     # Vocabulary library
│       ├── TranslatorScreen.tsx     # Marathi ↔ English translator
│       └── ChatScreen.tsx           # AI Chat Tutor
│
├── 📚  Project_context/             # Developer learning docs & SQL reference
│   ├── current_going.md                      # Day 1–2 guide
│   ├── current_going_day3.md                 # Day 3: Vocabulary feature
│   ├── current_going_day4.md                 # Day 4: Translator feature
│   ├── current_going_day5.md                 # Day 5: AI Chat + MVP delivery
│   ├── phase2_roadmap.md                     # 📍 Phase 2 full plan
│   └── pgsql_queries/
│       ├── pgadmin_1.sql                     # Day 1–2 real queries
│       ├── upcoming_queries_after_day3.sql   # Day 4–6 SQL reference
│       └── pgsql_mysql_practicalapproach.sql # Interview prep SQL
│
├── 📄  LICENSE
└── 📄  README.md
```

---

## 🚀 Getting Started (For Authorized Developers)

> 💬 *Reach out to THAELON for environment credentials before starting.*

### Prerequisites

- ✅ Node.js 18+
- ✅ PostgreSQL 14+
- ✅ Expo CLI — `npm install -g expo-cli`

### 🖥️ Backend Setup

```bash
cd backend
npm install

# Get .env from THAELON team — NEVER commit this file ⚠️
cp .env.example .env

# Start development server
npm run dev
# Server running at http://localhost:3000 🎉
```

### 📱 Frontend Setup

```bash
cd frontend
npm install

# Start Expo development server
npx expo start

# 📲 Scan the QR code with Expo Go on your phone
# 💻 Press 'a' for Android emulator
# 🍎 Press 'i' for iOS simulator
```

### 🗄️ Database Setup

```bash
# Connect to PostgreSQL
psql -U postgres

# Run SQL setup files in order:
# 1️⃣  Project_context/pgsql_queries/pgadmin_1.sql
```

### 🔑 Environment Variables

```env
# backend/.env — ⚠️ NEVER commit this file to git
PORT=3000
DATABASE_URL=postgresql://postgres:password@localhost:5432/hiswara
JWT_SECRET=your_strong_secret_key_here
```

---

## 📡 API Endpoints (MVP 1)

```
🔐  AUTH
    POST   /auth/register          Register new user account
    POST   /auth/login             Login → receive JWT token

📖  VOCABULARY
    GET    /vocabulary/today       Word of the Day
    GET    /vocabulary/list        All vocabulary words
    POST   /vocabulary/learn       Mark a word as learned ✅

🔄  TRANSLATOR
    POST   /translate              Translate phrase (mr-en or en-mr)
    GET    /translate/history      User's full translation history

🤖  AI CHAT
    POST   /chat/sessions          Create a new chat session
    POST   /chat/sessions/:id/messages   Send message → get AI reply
    GET    /chat/sessions          List all user sessions
    GET    /chat/sessions/:id      Get messages in a session
```

---

## 🔒 Security

We take security seriously. Here's what's in place: 🛡️

- 🔑 Passwords are **bcrypt hashed** — plain text passwords never stored
- 🎟️ **JWT tokens** expire and require re-login
- 🔐 **All routes** (except `/auth`) are protected by JWT middleware
- 🧱 **Parameterized SQL queries** everywhere — zero SQL injection risk
- 👤 **Session ownership** verified before any chat access
- 🚫 **`.env` file** is in `.gitignore` — secrets never reach GitHub

> 🐛 **Found a security vulnerability?**
> Please report responsibly: [gangardekishor87@gmail.com](mailto:gangardekishor87@gmail.com)

---

## 🤝 Contributing

hiSwara is a **proprietary product** owned by THAELON.
Contributions are only accepted from authorized team members under a signed agreement.

Interested in collaborating or partnering?
👉 Visit [THAELON](https://k871git.github.io/thaelon/) or reach out at [gangardekishor87@gmail.com](mailto:gangardekishor87@gmail.com)

See [LICENSE](LICENSE) for full legal terms.

---

## 📜 License

```
Copyright © 2026 THAELON. All Rights Reserved.
```

This software is **proprietary and confidential**.
Unauthorized use, copying, distribution, or modification is strictly prohibited.

See [LICENSE](LICENSE) for complete terms.

---

<div align="center">

**🌟 hiSwara — Where Every Word Builds Confidence 🌟**

*Developed with passion and purpose by*
**[THAELON](https://k871git.github.io/thaelon/)**

[🌐 Website](https://k871git.github.io/thaelon/) · [📧 Contact](mailto:gangardekishor87@gmail.com)

*© 2026 THAELON. Building language confidence, one word at a time. ❤️*

</div>
