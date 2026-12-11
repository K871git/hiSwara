# hiSwara — Day 2 Guide (Authentication)

**Date:** December 1, 2026
**Deadline:** December 5, 2026
**Goal Today:** User can Register, Login, and reach Home screen. JWT token stored.

---

## Day 1 Done ✅

- Expo frontend running in browser
- Express backend running on port 5000
- PostgreSQL connected
- Health check working end-to-end

---

## What We Build Today

```
Register Screen  →  POST /auth/register  →  users table  →  returns JWT
Login Screen     →  POST /auth/login     →  users table  →  returns JWT
JWT stored in AsyncStorage
Home Screen shown after login
```

---

## Folder Structure After Today

```
backend/
├── src/
│   ├── controllers/
│   │   └── authController.ts    ← register + login logic
│   ├── routes/
│   │   └── auth.ts              ← route definitions
│   ├── middleware/
│   │   └── auth.ts              ← JWT verification
│   ├── db/
│   │   └── index.ts             ← already done ✅
│   └── index.ts                 ← add auth routes here

frontend/
├── screens/
│   ├── WelcomeScreen.tsx
│   ├── RegisterScreen.tsx
│   ├── LoginScreen.tsx
│   └── HomeScreen.tsx
├── utils/
│   └── storage.ts               ← AsyncStorage helper
└── App.tsx                      ← navigation setup
```

---

## Step 1 — Install New Packages

### Backend — in `backend/` terminal

```bash
npm install bcryptjs jsonwebtoken
npm install -D @types/bcryptjs @types/jsonwebtoken
```

**Why:**
- `bcryptjs` — hashes passwords before storing. Never store plain passwords.
- `jsonwebtoken` — creates and verifies JWT tokens for auth.

### Frontend — in `frontend/` terminal

```bash
npx expo install @react-native-async-storage/async-storage
npx expo install @react-navigation/native @react-navigation/native-stack
npx expo install react-native-screens react-native-safe-area-context
```

**Why:**
- `async-storage` — stores JWT token on device so user stays logged in
- `react-navigation` — handles moving between screens (Welcome → Register → Home etc.)
- `react-native-screens` + `react-native-safe-area-context` — required by navigation

---

## Step 2 — Update `backend/.env`

Add `JWT_SECRET` to your existing `.env` file:

```
PORT=5000
DATABASE_URL=postgresql://postgres:myPostgress@localhost:5432/hiswara
JWT_SECRET=hiswara-jwt-secret-key-2026
```

**Why:** JWT tokens are signed with this secret key. Never commit this to GitHub.

---

## Step 3 — Create Users Table in PostgreSQL

Open pgAdmin → Query Tool → run:

```sql
CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  email VARCHAR(255) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  native_language VARCHAR(50) DEFAULT 'marathi',
  created_at TIMESTAMP DEFAULT NOW()
);
```

**Why each column:**
- `id` — unique identifier, auto-increments
- `name` — user's display name
- `email` — unique, used for login
- `password_hash` — bcrypt hashed password, never plain text
- `native_language` — default marathi, used for AI tutor later
- `created_at` — when account was created

Verify table created:
```sql
\dt
```

---

## Step 4 — Backend: Auth Routes

Create file `backend/src/routes/auth.ts`:

```typescript
import { Router } from 'express';
import { register, login } from '../controllers/authController';

const router = Router();

router.post('/register', register);
router.post('/login', login);

export default router;
```

**Why:** Routes just define the URL and which controller function handles it. Business logic stays in controllers.

---

## Step 5 — Backend: Auth Controller

Create file `backend/src/controllers/authController.ts`:

```typescript
import { Request, Response } from 'express';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import pool from '../db';

const JWT_SECRET = process.env.JWT_SECRET || 'hiswara-secret';

export const register = async (req: Request, res: Response) => {
  const { name, email, password, native_language = 'marathi' } = req.body;

  if (!name || !email || !password) {
    res.status(400).json({ message: 'Name, email and password are required' });
    return;
  }

  try {
    const existing = await pool.query(
      'SELECT id FROM users WHERE email = $1',
      [email]
    );

    if (existing.rows.length > 0) {
      res.status(409).json({ message: 'Email already registered' });
      return;
    }

    const password_hash = await bcrypt.hash(password, 10);

    const result = await pool.query(
      `INSERT INTO users (name, email, password_hash, native_language)
       VALUES ($1, $2, $3, $4)
       RETURNING id, name, email, native_language`,
      [name, email, password_hash, native_language]
    );

    const user = result.rows[0];
    const token = jwt.sign(
      { userId: user.id, email: user.email },
      JWT_SECRET,
      { expiresIn: '7d' }
    );

    res.status(201).json({ token, user });
  } catch (err) {
    console.error('Register error:', err);
    res.status(500).json({ message: 'Server error' });
  }
};

export const login = async (req: Request, res: Response) => {
  const { email, password } = req.body;

  if (!email || !password) {
    res.status(400).json({ message: 'Email and password are required' });
    return;
  }

  try {
    const result = await pool.query(
      'SELECT * FROM users WHERE email = $1',
      [email]
    );

    if (result.rows.length === 0) {
      res.status(401).json({ message: 'Invalid email or password' });
      return;
    }

    const user = result.rows[0];
    const valid = await bcrypt.compare(password, user.password_hash);

    if (!valid) {
      res.status(401).json({ message: 'Invalid email or password' });
      return;
    }

    const token = jwt.sign(
      { userId: user.id, email: user.email },
      JWT_SECRET,
      { expiresIn: '7d' }
    );

    res.json({
      token,
      user: { id: user.id, name: user.name, email: user.email },
    });
  } catch (err) {
    console.error('Login error:', err);
    res.status(500).json({ message: 'Server error' });
  }
};
```

**Why `return` after `res.json()`:**
Express 5 with TypeScript — `res.json()` returns `void`. Using `return` stops the function from continuing after sending a response.

**Why `bcrypt.hash(password, 10)`:**
The `10` is the salt rounds — how many times the password is hashed. 10 is the standard balance of security vs speed.

---

## Step 6 — Backend: Auth Middleware

Create file `backend/src/middleware/auth.ts`:

```typescript
import { Request, Response, NextFunction } from 'express';
import jwt from 'jsonwebtoken';

const JWT_SECRET = process.env.JWT_SECRET || 'hiswara-secret';

export interface AuthRequest extends Request {
  userId?: number;
  userEmail?: string;
}

export const authenticate = (
  req: AuthRequest,
  res: Response,
  next: NextFunction
) => {
  const authHeader = req.headers.authorization;

  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    res.status(401).json({ message: 'No token provided' });
    return;
  }

  const token = authHeader.split(' ')[1];

  try {
    const decoded = jwt.verify(token, JWT_SECRET) as {
      userId: number;
      email: string;
    };
    req.userId = decoded.userId;
    req.userEmail = decoded.email;
    next();
  } catch {
    res.status(401).json({ message: 'Invalid or expired token' });
  }
};
```

**Why:** Every protected route (vocabulary, progress, chat) will use this middleware to verify the user is logged in before letting them through.

---

## Step 7 — Update `backend/src/index.ts`

Add auth routes to your existing index.ts:

```typescript
import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import pool from './db';
import authRoutes from './routes/auth';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());

// Routes
app.use('/auth', authRoutes);

// Health check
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

## Step 8 — Test Backend with curl/Postman

Before building frontend screens, verify auth APIs work.

**Test Register:**
```bash
curl -X POST http://localhost:5000/auth/register \
  -H "Content-Type: application/json" \
  -d "{\"name\":\"Kishor\",\"email\":\"test@hiswara.com\",\"password\":\"test1234\"}"
```

Expected response:
```json
{
  "token": "eyJhbGc...",
  "user": {
    "id": 1,
    "name": "Kishor",
    "email": "test@hiswara.com",
    "native_language": "marathi"
  }
}
```

**Test Login:**
```bash
curl -X POST http://localhost:5000/auth/login \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"test@hiswara.com\",\"password\":\"test1234\"}"
```

Expected response:
```json
{
  "token": "eyJhbGc...",
  "user": { "id": 1, "name": "Kishor", "email": "test@hiswara.com" }
}
```

**Backend auth done ✅ — move to frontend**

---

## Step 9 — Frontend: Create Folders

Inside `frontend/` folder:

```bash
mkdir screens utils
```

---

## Step 10 — Frontend: Storage Helper

Create file `frontend/utils/storage.ts`:

```typescript
import AsyncStorage from '@react-native-async-storage/async-storage';

const TOKEN_KEY = 'hiswara_token';
const USER_KEY = 'hiswara_user';

export const saveToken = async (token: string) => {
  await AsyncStorage.setItem(TOKEN_KEY, token);
};

export const getToken = async () => {
  return await AsyncStorage.getItem(TOKEN_KEY);
};

export const saveUser = async (user: object) => {
  await AsyncStorage.setItem(USER_KEY, JSON.stringify(user));
};

export const getUser = async () => {
  const user = await AsyncStorage.getItem(USER_KEY);
  return user ? JSON.parse(user) : null;
};

export const clearStorage = async () => {
  await AsyncStorage.multiRemove([TOKEN_KEY, USER_KEY]);
};
```

**Why:** Centralizes all token/user storage in one place. Every screen imports from here — no duplicated AsyncStorage code.

---

## Step 11 — Frontend: Welcome Screen

Create file `frontend/screens/WelcomeScreen.tsx`:

```typescript
import { View, Text, StyleSheet, TouchableOpacity } from 'react-native';

export default function WelcomeScreen({ navigation }: any) {
  return (
    <View style={styles.container}>
      <Text style={styles.title}>hiSwara</Text>
      <Text style={styles.tagline}>Your Voice. Your Language. Your World.</Text>
      <Text style={styles.subtitle}>
        Learn English confidently — in your own language
      </Text>

      <TouchableOpacity
        style={styles.primaryBtn}
        onPress={() => navigation.navigate('Register')}
      >
        <Text style={styles.primaryBtnText}>Get Started</Text>
      </TouchableOpacity>

      <TouchableOpacity
        style={styles.secondaryBtn}
        onPress={() => navigation.navigate('Login')}
      >
        <Text style={styles.secondaryBtnText}>Already have an account? Login</Text>
      </TouchableOpacity>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#fff',
    alignItems: 'center',
    justifyContent: 'center',
    padding: 32,
  },
  title: {
    fontSize: 48,
    fontWeight: 'bold',
    color: '#4F46E5',
    marginBottom: 8,
  },
  tagline: {
    fontSize: 14,
    color: '#888',
    marginBottom: 16,
    textAlign: 'center',
  },
  subtitle: {
    fontSize: 16,
    color: '#444',
    textAlign: 'center',
    marginBottom: 48,
    lineHeight: 24,
  },
  primaryBtn: {
    backgroundColor: '#4F46E5',
    paddingVertical: 16,
    paddingHorizontal: 48,
    borderRadius: 12,
    width: '100%',
    alignItems: 'center',
    marginBottom: 16,
  },
  primaryBtnText: {
    color: '#fff',
    fontSize: 16,
    fontWeight: '600',
  },
  secondaryBtn: {
    padding: 12,
  },
  secondaryBtnText: {
    color: '#4F46E5',
    fontSize: 14,
  },
});
```

---

## Step 12 — Frontend: Register Screen

Create file `frontend/screens/RegisterScreen.tsx`:

```typescript
import { useState } from 'react';
import {
  View, Text, TextInput, TouchableOpacity,
  StyleSheet, ActivityIndicator, Alert,
} from 'react-native';
import { saveToken, saveUser } from '../utils/storage';

export default function RegisterScreen({ navigation }: any) {
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [loading, setLoading] = useState(false);

  const handleRegister = async () => {
    if (!name || !email || !password) {
      Alert.alert('Error', 'All fields are required');
      return;
    }

    setLoading(true);
    try {
      const res = await fetch('http://localhost:5000/auth/register', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name, email, password }),
      });

      const data = await res.json();

      if (!res.ok) {
        Alert.alert('Error', data.message || 'Registration failed');
        return;
      }

      await saveToken(data.token);
      await saveUser(data.user);
      navigation.reset({ index: 0, routes: [{ name: 'Home' }] });
    } catch (err) {
      Alert.alert('Error', 'Could not connect to server');
    } finally {
      setLoading(false);
    }
  };

  return (
    <View style={styles.container}>
      <Text style={styles.title}>Create Account</Text>
      <Text style={styles.subtitle}>Start your English learning journey</Text>

      <TextInput
        style={styles.input}
        placeholder="Full Name"
        value={name}
        onChangeText={setName}
        autoCapitalize="words"
      />
      <TextInput
        style={styles.input}
        placeholder="Email"
        value={email}
        onChangeText={setEmail}
        keyboardType="email-address"
        autoCapitalize="none"
      />
      <TextInput
        style={styles.input}
        placeholder="Password"
        value={password}
        onChangeText={setPassword}
        secureTextEntry
      />

      <TouchableOpacity
        style={[styles.btn, loading && styles.btnDisabled]}
        onPress={handleRegister}
        disabled={loading}
      >
        {loading ? (
          <ActivityIndicator color="#fff" />
        ) : (
          <Text style={styles.btnText}>Create Account</Text>
        )}
      </TouchableOpacity>

      <TouchableOpacity onPress={() => navigation.navigate('Login')}>
        <Text style={styles.link}>Already have an account? Login</Text>
      </TouchableOpacity>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#fff',
    padding: 32,
    justifyContent: 'center',
  },
  title: {
    fontSize: 28,
    fontWeight: 'bold',
    color: '#1a1a1a',
    marginBottom: 8,
  },
  subtitle: {
    fontSize: 14,
    color: '#888',
    marginBottom: 32,
  },
  input: {
    borderWidth: 1,
    borderColor: '#ddd',
    borderRadius: 10,
    padding: 14,
    fontSize: 15,
    marginBottom: 16,
    backgroundColor: '#fafafa',
  },
  btn: {
    backgroundColor: '#4F46E5',
    padding: 16,
    borderRadius: 12,
    alignItems: 'center',
    marginTop: 8,
    marginBottom: 16,
  },
  btnDisabled: {
    opacity: 0.6,
  },
  btnText: {
    color: '#fff',
    fontSize: 16,
    fontWeight: '600',
  },
  link: {
    color: '#4F46E5',
    textAlign: 'center',
    fontSize: 14,
  },
});
```

---

## Step 13 — Frontend: Login Screen

Create file `frontend/screens/LoginScreen.tsx`:

```typescript
import { useState } from 'react';
import {
  View, Text, TextInput, TouchableOpacity,
  StyleSheet, ActivityIndicator, Alert,
} from 'react-native';
import { saveToken, saveUser } from '../utils/storage';

export default function LoginScreen({ navigation }: any) {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [loading, setLoading] = useState(false);

  const handleLogin = async () => {
    if (!email || !password) {
      Alert.alert('Error', 'Email and password are required');
      return;
    }

    setLoading(true);
    try {
      const res = await fetch('http://localhost:5000/auth/login', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email, password }),
      });

      const data = await res.json();

      if (!res.ok) {
        Alert.alert('Error', data.message || 'Login failed');
        return;
      }

      await saveToken(data.token);
      await saveUser(data.user);
      navigation.reset({ index: 0, routes: [{ name: 'Home' }] });
    } catch (err) {
      Alert.alert('Error', 'Could not connect to server');
    } finally {
      setLoading(false);
    }
  };

  return (
    <View style={styles.container}>
      <Text style={styles.title}>Welcome Back</Text>
      <Text style={styles.subtitle}>Login to continue learning</Text>

      <TextInput
        style={styles.input}
        placeholder="Email"
        value={email}
        onChangeText={setEmail}
        keyboardType="email-address"
        autoCapitalize="none"
      />
      <TextInput
        style={styles.input}
        placeholder="Password"
        value={password}
        onChangeText={setPassword}
        secureTextEntry
      />

      <TouchableOpacity
        style={[styles.btn, loading && styles.btnDisabled]}
        onPress={handleLogin}
        disabled={loading}
      >
        {loading ? (
          <ActivityIndicator color="#fff" />
        ) : (
          <Text style={styles.btnText}>Login</Text>
        )}
      </TouchableOpacity>

      <TouchableOpacity onPress={() => navigation.navigate('Register')}>
        <Text style={styles.link}>Don't have an account? Register</Text>
      </TouchableOpacity>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#fff',
    padding: 32,
    justifyContent: 'center',
  },
  title: {
    fontSize: 28,
    fontWeight: 'bold',
    color: '#1a1a1a',
    marginBottom: 8,
  },
  subtitle: {
    fontSize: 14,
    color: '#888',
    marginBottom: 32,
  },
  input: {
    borderWidth: 1,
    borderColor: '#ddd',
    borderRadius: 10,
    padding: 14,
    fontSize: 15,
    marginBottom: 16,
    backgroundColor: '#fafafa',
  },
  btn: {
    backgroundColor: '#4F46E5',
    padding: 16,
    borderRadius: 12,
    alignItems: 'center',
    marginTop: 8,
    marginBottom: 16,
  },
  btnDisabled: {
    opacity: 0.6,
  },
  btnText: {
    color: '#fff',
    fontSize: 16,
    fontWeight: '600',
  },
  link: {
    color: '#4F46E5',
    textAlign: 'center',
    fontSize: 14,
  },
});
```

---

## Step 14 — Frontend: Home Screen

Create file `frontend/screens/HomeScreen.tsx`:

```typescript
import { useEffect, useState } from 'react';
import { View, Text, StyleSheet, TouchableOpacity } from 'react-native';
import { getUser, clearStorage } from '../utils/storage';

export default function HomeScreen({ navigation }: any) {
  const [user, setUser] = useState<any>(null);

  useEffect(() => {
    getUser().then(setUser);
  }, []);

  const handleLogout = async () => {
    await clearStorage();
    navigation.reset({ index: 0, routes: [{ name: 'Welcome' }] });
  };

  return (
    <View style={styles.container}>
      <Text style={styles.greeting}>
        नमस्कार, {user?.name || 'User'} 👋
      </Text>
      <Text style={styles.subtitle}>What would you like to practice today?</Text>

      <View style={styles.cardRow}>
        <View style={styles.card}>
          <Text style={styles.cardEmoji}>📖</Text>
          <Text style={styles.cardTitle}>Daily Word</Text>
          <Text style={styles.cardSub}>Coming Day 3</Text>
        </View>
        <View style={styles.card}>
          <Text style={styles.cardEmoji}>🔄</Text>
          <Text style={styles.cardTitle}>Translate</Text>
          <Text style={styles.cardSub}>Coming Day 4</Text>
        </View>
      </View>

      <View style={styles.cardRow}>
        <View style={styles.card}>
          <Text style={styles.cardEmoji}>💬</Text>
          <Text style={styles.cardTitle}>AI Practice</Text>
          <Text style={styles.cardSub}>Coming Day 5</Text>
        </View>
        <View style={styles.card}>
          <Text style={styles.cardEmoji}>📊</Text>
          <Text style={styles.cardTitle}>Progress</Text>
          <Text style={styles.cardSub}>Coming Day 6</Text>
        </View>
      </View>

      <TouchableOpacity style={styles.logoutBtn} onPress={handleLogout}>
        <Text style={styles.logoutText}>Logout</Text>
      </TouchableOpacity>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#fff',
    padding: 24,
    paddingTop: 60,
  },
  greeting: {
    fontSize: 24,
    fontWeight: 'bold',
    color: '#1a1a1a',
    marginBottom: 8,
  },
  subtitle: {
    fontSize: 14,
    color: '#888',
    marginBottom: 32,
  },
  cardRow: {
    flexDirection: 'row',
    gap: 16,
    marginBottom: 16,
  },
  card: {
    flex: 1,
    backgroundColor: '#F5F5FF',
    borderRadius: 16,
    padding: 20,
    alignItems: 'center',
  },
  cardEmoji: {
    fontSize: 32,
    marginBottom: 8,
  },
  cardTitle: {
    fontSize: 15,
    fontWeight: '600',
    color: '#1a1a1a',
    marginBottom: 4,
  },
  cardSub: {
    fontSize: 11,
    color: '#aaa',
  },
  logoutBtn: {
    marginTop: 32,
    padding: 14,
    borderRadius: 10,
    borderWidth: 1,
    borderColor: '#ddd',
    alignItems: 'center',
  },
  logoutText: {
    color: '#888',
    fontSize: 14,
  },
});
```

---

## Step 15 — Frontend: Update App.tsx (Navigation)

Replace entire `frontend/App.tsx` with:

```typescript
import { useEffect, useState } from 'react';
import { NavigationContainer } from '@react-navigation/native';
import { createNativeStackNavigator } from '@react-navigation/native-stack';
import { ActivityIndicator, View } from 'react-native';
import { getToken } from './utils/storage';

import WelcomeScreen from './screens/WelcomeScreen';
import RegisterScreen from './screens/RegisterScreen';
import LoginScreen from './screens/LoginScreen';
import HomeScreen from './screens/HomeScreen';

const Stack = createNativeStackNavigator();

export default function App() {
  const [initialRoute, setInitialRoute] = useState<string | null>(null);

  useEffect(() => {
    getToken().then((token) => {
      setInitialRoute(token ? 'Home' : 'Welcome');
    });
  }, []);

  if (!initialRoute) {
    return (
      <View style={{ flex: 1, justifyContent: 'center', alignItems: 'center' }}>
        <ActivityIndicator size="large" color="#4F46E5" />
      </View>
    );
  }

  return (
    <NavigationContainer>
      <Stack.Navigator
        initialRouteName={initialRoute}
        screenOptions={{ headerShown: false }}
      >
        <Stack.Screen name="Welcome" component={WelcomeScreen} />
        <Stack.Screen name="Register" component={RegisterScreen} />
        <Stack.Screen name="Login" component={LoginScreen} />
        <Stack.Screen name="Home" component={HomeScreen} />
      </Stack.Navigator>
    </NavigationContainer>
  );
}
```

**Why `initialRoute` check:**
On app start, we check if a JWT token already exists in storage. If yes → go straight to Home. If no → show Welcome screen. This is the "stay logged in" behaviour.

---

## Step 16 — Run and Test Everything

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
1. Browser opens → Welcome screen shows
2. Click "Get Started" → Register screen
3. Fill name, email, password → submit
4. Home screen shows with your name
5. Click Logout → back to Welcome
6. Click Login → Login screen
7. Enter same email/password → Home screen again

**Day 2 done ✅**

---

## Day 2 Checklist

- [ ] Step 1  — Install bcryptjs, jsonwebtoken, navigation packages
- [ ] Step 2  — Add JWT_SECRET to .env
- [ ] Step 3  — Create users table in PostgreSQL
- [ ] Step 4  — Create `src/routes/auth.ts`
- [ ] Step 5  — Create `src/controllers/authController.ts`
- [ ] Step 6  — Create `src/middleware/auth.ts`
- [ ] Step 7  — Update `src/index.ts` with auth routes
- [ ] Step 8  — Test register + login with curl/Postman
- [ ] Step 9  — Create `screens/` and `utils/` folders in frontend
- [ ] Step 10 — Create `utils/storage.ts`
- [ ] Step 11 — Create `screens/WelcomeScreen.tsx`
- [ ] Step 12 — Create `screens/RegisterScreen.tsx`
- [ ] Step 13 — Create `screens/LoginScreen.tsx`
- [ ] Step 14 — Create `screens/HomeScreen.tsx`
- [ ] Step 15 — Replace `App.tsx` with navigation setup
- [ ] Step 16 — Run and test full Register → Login → Home → Logout flow

---

## Common Errors & Fixes

| Error | Cause | Fix |
|-------|-------|-----|
| `Cannot find module bcryptjs` | Package not installed | Run `npm install bcryptjs` in backend |
| `JWT_SECRET undefined` | .env not updated | Add JWT_SECRET to .env |
| `relation users does not exist` | Table not created | Run CREATE TABLE in pgAdmin |
| `Network request failed` | Backend not running | Start backend first with `npm run dev` |
| `Email already registered` | Duplicate register | Use different email or check DB |

---

## Day 3 Preview (Dec 2)

- Create `vocabulary` table
- `GET /vocabulary/today` — returns today's word with Marathi meaning
- Vocabulary screen with word card UI
- Mark as learned button
