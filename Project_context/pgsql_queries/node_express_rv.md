# Node + Express + TypeScript — Interview Q&A

> Everything you built in hiSwara backend Steps 1–9.
> Format: Question → Answer → Code from hiSwara → React connection.

---

## Q1. What is Express middleware and how does `app.use()` work?

**Answer:**  
Middleware is a function that sits between the incoming request and your route handler. Every `app.use()` call adds a function to a chain. Each function runs top-to-bottom. If a middleware doesn't call `next()`, the request stops there.

**Flow:**
```
Request hits server
  → app.use(cors())          ← adds CORS headers
  → app.use(express.json())  ← parses JSON body
  → app.use('/auth', authRoutes)  ← matches route, hands off
  → router.post('/register', register)  ← controller runs
  → res.json() sends response back
```

**From hiSwara `index.ts`:**
```ts
app.use(cors())             // middleware 1 — handles browser cross-origin
app.use(express.json())     // middleware 2 — parses req.body from JSON string
app.use('/auth', authRoutes) // middleware 3 — routes with /auth prefix
```

**React connection:**  
`express.json()` is WHY `req.body` has the data React sends via `fetch()` with `Content-Type: application/json`. Without it, `req.body` is `undefined`.

---

## Q2. Why use `$1, $2` in SQL queries instead of string interpolation?

**Answer:**  
Parameterized queries prevent SQL injection. The `pg` driver sends the query and values separately to PostgreSQL — values are never evaluated as SQL.

**WRONG — SQL injection risk:**
```ts
// If email = "' OR 1=1 --", attacker gets all users
pool.query(`SELECT * FROM users WHERE email = '${email}'`)
```

**RIGHT — hiSwara pattern:**
```ts
pool.query("SELECT id FROM users WHERE email = $1", [email])
```

**BTS:**  
PostgreSQL receives: `SELECT id FROM users WHERE email = $1` + `['attacker@x.com']`  
It treats `$1` as a literal string value — never executes it as SQL.

**Laravel analogy:** Same as `DB::table('users')->where('email', $email)` — Eloquent does parameterization for you. Here you do it manually but the concept is identical.

---

## Q3. What is bcrypt and why `10` salt rounds?

**Answer:**  
bcrypt is a one-way hashing algorithm. You can never reverse it back to the original password. `10` = number of times the password is processed — more rounds = slower hash = harder to brute force.

**From hiSwara `authController.ts`:**
```ts
// Register — hash before storing
const password_hash = await bcrypt.hash(password, 10)
// Stores: "$2b$10$KIYNk6Hq3fN..." in DB — not the real password

// Login — compare input against stored hash
const valid = await bcrypt.compare(password, user.password_hash)
// Returns true/false — never decrypts, re-hashes and compares
```

**Why 10 rounds:**
- `10` = 2^10 = 1024 internal iterations
- Takes ~100ms on modern hardware — acceptable for login
- `12` = 4x slower, `14` = 16x slower
- 10 is the industry standard balance

**React connection:**  
React sends plain `password` in the request body. Express receives it, bcrypt hashes it, stores the hash. React never sees the hash — it only gets back `token + user`.

---

## Q4. What is JWT — what's actually inside the token?

**Answer:**  
JWT (JSON Web Token) = 3 base64-encoded parts separated by dots:  
`header.payload.signature`

**From hiSwara:**
```ts
const token = jwt.sign(
  { userId: user.id, email: user.email },  // ← payload (visible to anyone)
  JWT_SECRET,                               // ← used to create signature
  { expiresIn: '7d' }                       // ← expiry baked into payload
)
```

**Decoded payload looks like:**
```json
{
  "userId": 1,
  "email": "kishor@hiswara.com",
  "iat": 1733000000,
  "exp": 1733604800
}
```

**Key point:** Payload is NOT encrypted — just encoded. Anyone can read it.  
The signature is what makes it tamper-proof. If someone modifies the payload, the signature won't match — `jwt.verify()` throws.

**React connection:**  
React stores this token in AsyncStorage. On every protected API call, React sends it as:  
`Authorization: Bearer eyJhbGc...`  
The middleware verifies the signature — no DB lookup needed.

---

## Q5. Why extend `Request` with `AuthRequest` interface?

**Answer:**  
Express's `Request` type doesn't have `userId` or `userEmail` by default. TypeScript won't allow adding properties that aren't in the type. Extending it with an interface tells TypeScript: "this Request CAN have these extra fields."

**From hiSwara `middleware/auth.ts`:**
```ts
export interface AuthRequest extends Request {
  userId?: number
  userEmail?: string
}

export const authenticate = (req: AuthRequest, res: Response, next: NextFunction) => {
  // After verification:
  req.userId = decoded.userId      // ✅ TS knows this exists on AuthRequest
  req.userEmail = decoded.email
  next()
}
```

**Why optional (`?`):**  
Route handlers that don't go through `authenticate` still use plain `Request`. The `?` means TypeScript won't force every route to have `userId` — only the ones where middleware ran.

**Where it's used in protected routes (future):**
```ts
router.get('/profile', authenticate, (req: AuthRequest, res: Response) => {
  const userId = req.userId  // ✅ available because middleware attached it
  res.json({ userId })
})
```

---

## Q6. What does `as unknown as` solve with `jwt.verify()`?

**Answer:**  
`jwt.verify()` returns `string | Jwt | JwtPayload | void` — a messy union type because the library covers all possible cases. TypeScript won't let you directly cast that to your specific shape.

**Without the double cast — TypeScript error:**
```ts
// ❌ Error: Conversion of type 'Jwt & JwtPayload & void'
// is not comparable to type '{ userId: number; email: string }'
const decoded = jwt.verify(token, JWT_SECRET) as { userId: number; email: string }
```

**Fix — hiSwara `middleware/auth.ts`:**
```ts
// ✅ as unknown = "trust me, I know what this is"
// then as { ... } = "and it's THIS specific shape"
const decoded = jwt.verify(token, JWT_SECRET) as unknown as {
  userId: number
  email: string
}
req.userId = decoded.userId   // ✅ TypeScript accepts this now
```

**When to use `as unknown as`:**  
Only when YOU know the runtime shape but TypeScript's type definitions are too broad to express it. It's an escape hatch — not abuse it.

---

## Q7. Why `return` before `res.status().json()`?

**Answer:**  
In Express 5 + TypeScript, `res.json()` returns `void`. Without `return`, the function continues executing after sending a response — which causes "headers already sent" errors if another `res.json()` is hit.

**WRONG — execution continues:**
```ts
export const register = async (req: Request, res: Response) => {
  if (!name) {
    res.status(400).json({ message: 'Name required' })
    // ❌ no return — falls through to the try block below
  }

  try {
    // This runs even though we already sent a 400 response!
    const result = await pool.query(...)
    res.status(201).json({ ... })  // ❌ "Cannot set headers after they are sent"
  }
}
```

**RIGHT — hiSwara pattern:**
```ts
if (!name || !email || !password) {
  res.status(400).json({ message: 'Name, email and password are required..!' })
  return   // ← stops function here, nothing below runs
}
```

**Laravel analogy:** Like `return response()->json([...])` in a Laravel controller — the `return` both sends the response AND exits the function.

---

## Q8. What is `dotenv` and why call it first?

**Answer:**  
`dotenv` reads your `.env` file and loads values into `process.env`. It MUST run before any code that reads `process.env` — otherwise those values are `undefined`.

**From hiSwara `index.ts`:**
```ts
import dotenv from 'dotenv'
dotenv.config()   // ← must be first, before pool or routes

const PORT = process.env.PORT || 5000          // ✅ 5000 from .env
const JWT_SECRET = process.env.JWT_SECRET || 'hiswara-secret'  // ✅
```

**`.env` file:**
```
PORT=5000
DATABASE_URL=postgresql://postgres:myPostgress@localhost:5432/hiswara
JWT_SECRET=hiswara-jwt-secret-key-2026
```

**Why `|| 'fallback'`:**  
In production, real values come from the server environment. The fallback is a safety net for local dev if `.env` is missing. Never commit `.env` to git — it's in `.gitignore`.

---

## Q9. What is CORS and why does React need it?

**Answer:**  
CORS = Cross-Origin Resource Sharing. Browsers block requests from one origin (e.g. `localhost:8081` — Expo) to a different origin (`localhost:5000` — Express) unless the server explicitly allows it.

**Without CORS — browser blocks the request:**
```
React (localhost:8081) → fetch('http://localhost:5000/auth/register')
Browser: "Blocked! Different origin. No CORS headers."
```

**With `cors()` middleware — Express adds headers:**
```
Access-Control-Allow-Origin: *
Access-Control-Allow-Methods: GET, POST, PUT, DELETE
```

**From hiSwara `index.ts`:**
```ts
import cors from 'cors'
app.use(cors())   // allows ALL origins — fine for dev
```

**Production — restrict to your domain:**
```ts
app.use(cors({ origin: 'https://hiswara.com' }))
```

**React connection:**  
Every `fetch()` call React makes goes through CORS check. This `app.use(cors())` is the reason those calls don't get blocked.

---

## Q10. How does the full auth flow work end-to-end?

**Answer:**  
Trace of a register request from React button tap to DB and back:

```
1. React: user fills form, taps "Create Account"
2. React: fetch('http://localhost:5000/auth/register', { method: 'POST', body: JSON.stringify({name, email, password}) })
3. Express: request hits app.use(cors()) → adds CORS headers
4. Express: app.use(express.json()) → parses body, populates req.body
5. Express: app.use('/auth', authRoutes) → matches, hands to router
6. Router: router.post('/register', register) → calls register function
7. Controller: destructures req.body → { name, email, password }
8. Controller: validates fields → missing? return 400
9. Controller: pool.query("SELECT id FROM users WHERE email = $1") → check duplicate
10. Controller: bcrypt.hash(password, 10) → generates password_hash
11. Controller: pool.query("INSERT INTO users ... RETURNING ...") → saves to DB
12. Controller: jwt.sign({ userId, email }, JWT_SECRET) → creates token
13. Controller: res.status(201).json({ token, user }) → sends response
14. React: receives { token, user } → saveToken() → navigation.reset() → Home screen
```

---

## Q11. What is a connection pool and why not `new Client()` each time?

**Answer:**  
A pool maintains multiple DB connections open and reuses them. Creating a new connection per request is slow (~50-100ms). Pool gives you an existing open connection instantly.

**From hiSwara `db/index.ts`:**
```ts
import { Pool } from 'pg'

const pool = new Pool({
  connectionString: process.env.DATABASE_URL
})

export default pool
```

**Usage — same pool, multiple queries:**
```ts
// authController.ts
const existing = await pool.query("SELECT id FROM users WHERE email = $1", [email])
const result = await pool.query("INSERT INTO users ...", [...])
```

**BTS:**  
Pool starts with ~10 open connections. `pool.query()` borrows one, runs the query, returns it. Next request gets it immediately. Single `new Client()` per request = new TCP handshake every time = slow at scale.

---

## Q12. What do HTTP status codes 400, 401, 409, 500 mean — and when to use each?

**Answer:**

| Code | Name | Used when |
|------|------|-----------|
| `200` | OK | successful GET / generic success |
| `201` | Created | new resource created (register ✅) |
| `400` | Bad Request | client sent wrong/missing data |
| `401` | Unauthorized | wrong credentials or no token |
| `409` | Conflict | resource already exists (duplicate email) |
| `500` | Server Error | unexpected crash — your fault, not theirs |

**From hiSwara:**
```ts
// 400 — fields missing (client's mistake)
res.status(400).json({ message: 'Name, email and password are required..!' })

// 401 — wrong password (not authenticated)
res.status(401).json({ message: 'Invalid email or password..!' })

// 409 — email already in DB (conflict)
res.status(409).json({ message: 'Email already registred' })

// 201 — user created successfully
res.status(201).json({ token, user })

// 500 — something crashed in try/catch
res.status(500).json({ message: 'Server error' })
```

**React connection:**  
React checks `res.ok` (true for 200-299). For 400/401/409, React reads `data.message` and shows an `Alert`. For 500, it shows a generic error message.

---

## Q13. What is the JWT middleware flow for protected routes?

**Answer:**  
Middleware runs BEFORE the controller. If token is invalid → returns 401 → controller never runs. If valid → attaches `userId` to `req` → controller runs.

```
Request: GET /vocabulary/today
  Headers: { Authorization: "Bearer eyJhbGc..." }

  → authenticate middleware runs first:
      extracts token from header
      jwt.verify(token, JWT_SECRET) → decodes payload
      req.userId = decoded.userId
      next() → passes to controller

  → controller runs:
      const userId = req.userId   // available from middleware
      const words = await pool.query("SELECT * FROM vocabulary WHERE user_id = $1", [userId])
      res.json(words.rows)
```

**Without valid token:**
```
Request: GET /vocabulary/today
  Headers: { Authorization: "Bearer INVALID_TOKEN" }

  → authenticate middleware:
      jwt.verify throws error
      return res.status(401).json({ message: 'Invalid or expired token' })
      // Controller NEVER runs
```

**How to protect a route:**
```ts
import { authenticate } from '../middleware/auth'

// Unprotected — anyone can call
router.post('/register', register)
router.post('/login', login)

// Protected — must have valid JWT
router.get('/profile', authenticate, getProfile)
router.get('/vocabulary', authenticate, getVocabulary)
```

---

## Q14. What is `async/await` and how does it relate to PostgreSQL queries?

**Answer:**  
`pool.query()` returns a Promise — the DB query runs asynchronously (not instant). `await` pauses the function until the Promise resolves. `async` on the function declares it can use `await`.

**Without async/await — callback hell:**
```ts
pool.query("SELECT * FROM users", (err, result) => {
  if (err) { ... }
  bcrypt.compare(password, result.rows[0].password_hash, (err, valid) => {
    if (!valid) { ... }
    jwt.sign({ ... }, JWT_SECRET, (err, token) => {
      res.json({ token })
    })
  })
})
```

**With async/await — hiSwara pattern:**
```ts
export const login = async (req: Request, res: Response) => {
  try {
    const result = await pool.query(`SELECT * FROM users WHERE email=$1`, [email])
    const valid = await bcrypt.compare(password, result.rows[0].password_hash)
    const token = jwt.sign({ userId: user.id }, JWT_SECRET, { expiresIn: '7d' })
    res.json({ token })
  } catch (err) {
    res.status(500).json({ message: 'Server error' })
  }
}
```

**Why `try/catch`:**  
Any `await` can throw. `pool.query` throws if DB is down. `bcrypt.compare` throws on corrupt hash. Without `try/catch`, an uncaught error crashes the Express server.

---

## Q15. How does the TypeScript compile pipeline work in this project?

**Answer:**  
Raw `.ts` → TypeScript compiler (`tsc`) → JavaScript → Node.js executes.  
In dev mode, `tsx` does this on-the-fly without a build step.

**From hiSwara `package.json`:**
```json
{
  "scripts": {
    "dev": "tsx watch src/index.ts",
    "build": "tsc",
    "start": "node dist/index.js"
  }
}
```

**Three modes:**
```
Dev:        tsx watch src/index.ts   → compiles + runs + hot reload
Build:      tsc                      → outputs to dist/ folder
Production: node dist/index.js       → runs compiled JS, no TypeScript overhead
```

**Why `tsx` replaced `ts-node`:**  
`ts-node` had compatibility issues with ES modules and newer TypeScript versions. `tsx` is faster, uses esbuild under the hood, handles both CJS and ESM.

**TypeScript's job in Express:**
- Catches wrong types on `req.body` access
- Forces you to handle `null | undefined` from DB results
- Autocompletes Express `Request`, `Response`, `NextFunction` correctly
- Prevents `jwt.verify()` type mistakes at compile, not runtime

---

## Flow Summary — hiSwara Backend to Frontend

```
React Native (Expo Web)
  │
  │  fetch('http://localhost:5000/auth/register', { body: JSON.stringify({...}) })
  │
  ▼
Express Server (Node.js + TypeScript)
  │
  ├── app.use(cors())          → allows React origin
  ├── app.use(express.json())  → parses request body
  │
  ├── POST /auth/register → register()
  │     ├── validate fields
  │     ├── check duplicate email (pg pool)
  │     ├── bcrypt.hash(password, 10)
  │     ├── INSERT INTO users (pg pool)
  │     └── jwt.sign() → return { token, user }
  │
  └── POST /auth/login → login()
        ├── SELECT user by email (pg pool)
        ├── bcrypt.compare(password, hash)
        └── jwt.sign() → return { token, user }

  ↓
PostgreSQL
  └── users table: id, name, email, password_hash, native_language, created_at
```
