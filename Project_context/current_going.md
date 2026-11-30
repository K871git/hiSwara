# hiSwara — Day 1 Guide (Step 4 to End)

**Date:** November 30, 2026  
**Deadline:** December 5, 2026  
**Goal Today:** Backend + Frontend running and talking to each other in browser

---

## What We Are Building

```
Chrome Browser
     ↓ opens
Expo App (frontend/) → localhost:8081
     ↓ calls API
Express Server (backend/) → localhost:5000
     ↓ queries
PostgreSQL → hiswara database
```

What you will see in browser when Day 1 is done:

```
hiSwara
Your Voice. Your Language. Your World.

Server: hiSwara backend is running
Database: connected        ← green
```

---

## Steps 1–3 — ALREADY DONE ✅

- Expo frontend initialized in `frontend/`
- Node.js backend packages installed in `backend/`
- `.gitignore` files created (node_modules excluded)

---

## Step 4 — Create Backend Folder Structure

**What:** Create organized folders inside `backend/src/`  
**Why:** Each folder has one clear job — keeps code clean and easy to find

Open terminal, go to `backend/` folder:

```bash
cd backend
mkdir src src\routes src\controllers src\middleware src\db
```

Final structure:

```
backend/
├── src/
│   ├── routes/         → API route files (Day 2+)
│   ├── controllers/    → Business logic (Day 2+)
│   ├── middleware/     → Auth checks (Day 2+)
│   ├── db/
│   │   └── index.ts   → PostgreSQL connection
│   └── index.ts       → Server starts here
├── .env               → Secrets — never commit this
├── package.json       → Dependencies + scripts
└── tsconfig.json      → TypeScript settings
```

---

## Step 5 — Create Core Backend Files

> These files are already written to disk by Claude.  
> Just open them in VSCode and verify they look correct.  
> Only action needed: update `.env` with your PostgreSQL password.

---

### File: `backend/tsconfig.json`

**What:** TypeScript compiler settings  
**Why:** You write TypeScript, Node.js runs JavaScript — `tsc` converts it. This tells it where to read from (`src/`) and write to (`dist/`)

```json
{
  "compilerOptions": {
    "target": "ES2020",
    "module": "commonjs",
    "rootDir": "./src",
    "outDir": "./dist",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "resolveJsonModule": true
  },
  "include": ["src/**/*"],
  "exclude": ["node_modules", "dist"]
}
```

---

### File: `backend/package.json`

**What:** Project config + run scripts  
**Why:** `npm run dev` starts the server. Nodemon watches your files — when you save a file, server auto-restarts

```json
{
  "name": "hiswara-backend",
  "version": "1.0.0",
  "description": "hiSwara Backend API",
  "main": "dist/index.js",
  "scripts": {
    "dev": "nodemon --exec ts-node src/index.ts",
    "build": "tsc",
    "start": "node dist/index.js"
  },
  "dependencies": {
    "cors": "^2.8.6",
    "dotenv": "^18.0.10",
    "express": "^5.3.0",
    "pg": "^8.23.1"
  },
  "devDependencies": {
    "@types/cors": "^2.8.19",
    "@types/express": "^5.0.6",
    "@types/node": "^26.6.11",
    "@types/pg": "^8.23.1",
    "nodemon": "^3.1.14",
    "ts-node": "^10.9.2",
    "typescript": "^7.0.2"
  }
}
```

---

### File: `backend/src/db/index.ts`

**What:** PostgreSQL connection pool  
**Why:** A "pool" keeps multiple DB connections open and reuses them — much faster than opening a new connection per request. All routes will import and use this single pool.

```typescript
import { Pool } from 'pg';
import dotenv from 'dotenv';

dotenv.config();

const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
});

pool.on('connect', () => {
  console.log('Connected to PostgreSQL database');
});

pool.on('error', (err) => {
  console.error('PostgreSQL connection error:', err.message);
});

export default pool;
```

---

### File: `backend/src/index.ts`

**What:** Main server entry point — Express starts here  
**Why:** This boots the server, sets up middleware (cors + json), defines the `/health` route to test everything is working, and listens on port 5000

```typescript
import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import pool from './db';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());

// Health check — confirms server + DB are alive
app.get('/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({
      status: 'hiSwara backend is running',
      database: 'connected',
    });
  } catch (err) {
    res.status(500).json({
      status: 'hiSwara backend is running',
      database: 'not connected',
    });
  }
});

app.listen(PORT, () => {
  console.log(`hiSwara backend running on http://localhost:${PORT}`);
});
```

---

### File: `backend/.env` ⚠️ ACTION REQUIRED

**What:** Secret configuration — passwords, ports  
**Why:** Never hardcode passwords in code. This file is in `.gitignore` so it never goes to GitHub

```
PORT=5000
DATABASE_URL=postgresql://postgres:YOUR_PASSWORD@localhost:5432/hiswara
```

> ⚠️ **Replace `YOUR_PASSWORD` with your actual PostgreSQL password before running the server**

---

### File: `frontend/App.tsx`

**What:** Main app screen — calls the backend health check and shows the result  
**Why:** Proves frontend and backend are connected. This is temporary — will be replaced with real screens on Day 2

```typescript
import { useEffect, useState } from 'react';
import { StyleSheet, Text, View, ActivityIndicator } from 'react-native';

export default function App() {
  const [status, setStatus] = useState('Connecting to backend...');
  const [dbStatus, setDbStatus] = useState('');
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    fetch('http://localhost:5000/health')
      .then(res => res.json())
      .then(data => {
        setStatus(data.status);
        setDbStatus(data.database);
        setLoading(false);
      })
      .catch(() => {
        setStatus('Backend not reachable');
        setDbStatus('');
        setLoading(false);
      });
  }, []);

  return (
    <View style={styles.container}>
      <Text style={styles.title}>hiSwara</Text>
      <Text style={styles.tagline}>Your Voice. Your Language. Your World.</Text>

      {loading ? (
        <ActivityIndicator size="large" color="#4F46E5" style={styles.loader} />
      ) : (
        <View style={styles.statusBox}>
          <Text style={styles.statusText}>Server: {status}</Text>
          {dbStatus ? (
            <Text style={[styles.statusText, dbStatus === 'connected' ? styles.green : styles.red]}>
              Database: {dbStatus}
            </Text>
          ) : null}
        </View>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#fff',
    alignItems: 'center',
    justifyContent: 'center',
    padding: 24,
  },
  title: {
    fontSize: 40,
    fontWeight: 'bold',
    color: '#4F46E5',
    marginBottom: 8,
  },
  tagline: {
    fontSize: 14,
    color: '#888',
    marginBottom: 32,
    textAlign: 'center',
  },
  loader: {
    marginTop: 16,
  },
  statusBox: {
    backgroundColor: '#F5F5FF',
    borderRadius: 12,
    padding: 20,
    alignItems: 'center',
    gap: 8,
  },
  statusText: {
    fontSize: 15,
    color: '#333',
  },
  green: {
    color: '#16a34a',
    fontWeight: '600',
  },
  red: {
    color: '#dc2626',
    fontWeight: '600',
  },
});
```

---

## Step 6 — Create PostgreSQL Database ⚠️ DO THIS MANUALLY

**What:** Create the `hiswara` database  
**Why:** Backend connects to this database. Must exist before server starts.

Open **pgAdmin** → open Query Tool → run:

```sql
CREATE DATABASE hiswara;
```

Then verify:

```sql
\l
```

You should see `hiswara` in the list.

---

## Step 7 — Run Backend Server ⚠️ DO THIS MANUALLY

**What:** Start Express server  
**Why:** Verify backend is working before connecting frontend

Open **Terminal 1**, go to `backend/`:

```bash
cd backend
npm run dev
```

Expected terminal output:

```
hiSwara backend running on http://localhost:5000
Connected to PostgreSQL database
```

Then open Chrome and visit:

```
http://localhost:5000/health
```

Expected response:

```json
{
  "status": "hiSwara backend is running",
  "database": "connected"
}
```

**Backend working ✅**

### Troubleshooting

| Problem | Fix |
|---------|-----|
| `database: not connected` | Check password in `.env` |
| `Cannot find module` | Re-check `tsconfig.json` |
| `Port already in use` | Change `PORT=5001` in `.env` |
| `hiswara does not exist` | Run `CREATE DATABASE hiswara` in pgAdmin |

---

## Step 8 — Run Frontend + Final Check ⚠️ DO THIS MANUALLY

**What:** Start Expo app in browser  
**Why:** Final verification — frontend talks to backend

Open **Terminal 2** (keep backend running in Terminal 1):

```bash
cd frontend
npx expo start --web
```

Chrome opens automatically at `localhost:8081`.

You should see:

```
hiSwara
Your Voice. Your Language. Your World.

Server: hiSwara backend is running
Database: connected        ← in green
```

**DAY 1 COMPLETE ✅**

---

## Day 1 Final Checklist

- [x] Step 1 — Expo frontend initialized
- [x] Step 2 — Backend packages installed
- [x] Step 3 — .gitignore files created
- [ ] Step 4 — Backend folder structure created (`mkdir src src\routes src\controllers src\middleware src\db`)
- [ ] Step 5 — Verify all files exist in VSCode + update `.env` password
- [ ] Step 6 — Create `hiswara` database in pgAdmin
- [ ] Step 7 — Backend running at `localhost:5000/health`
- [ ] Step 8 — Frontend shows server + database status in browser

---

## Rules to Remember

- Always run backend and frontend in **separate terminal tabs**
- Backend → `localhost:5000`
- Frontend → `localhost:8081`
- Never commit `.env` file
- Ask Claude before any schema changes or big decisions

---

## Day 2 Preview (Dec 1)

- Create `users` table in PostgreSQL
- `POST /auth/register` — create account
- `POST /auth/login` — login, returns JWT token
- Register screen in Expo
- Login screen in Expo
- Navigate to Home after login
