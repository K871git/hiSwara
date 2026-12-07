# React Fundamentals — hiSwara Dev Reference

> Each concept has TWO versions:
> 🌐 React Web — test this in Vite playground
> 📱 React Native — use this in hiSwara (Expo)
> 
> Concepts (hooks, state, props, fetch) are IDENTICAL. Only tags differ.

---

## 1. TSX vs JSX

| | JSX | TSX |
|---|---|---|
| File | `.jsx` | `.tsx` |
| Language | JavaScript | TypeScript |
| Props checked | ❌ runtime | ✅ compile time |

```tsx
// TSX — TypeScript catches wrong prop types BEFORE compile
function Greeting({ name }: { name: string }) { ... }

<Greeting name={42} />    // ❌ TS error — number not string
<Greeting name="Kishor" /> // ✅
```

**Laravel analogy:** JSX = PHP no type hints. TSX = PHP 8 strict types.

---

## 2. Components

**What:** A function that returns UI. React calls it, gets JSX, renders to screen.

---

### 🌐 React Web (Vite)
```tsx
function MyCard() {
  return (
    <div style={{ padding: 20, backgroundColor: '#F5F5FF', borderRadius: 12 }}>
      <p style={{ fontSize: 18, fontWeight: 'bold' }}>hiSwara</p>
      <p style={{ color: '#888' }}>Learn English in Marathi</p>
    </div>
  )
}

function App() {
  return (
    <div>
      <MyCard />
      <MyCard />
    </div>
  )
}

export default App
```

### 📱 React Native (hiSwara)
```tsx
import { View, Text } from 'react-native'

function MyCard() {
  return (
    <View style={{ padding: 20, backgroundColor: '#F5F5FF', borderRadius: 12 }}>
      <Text style={{ fontSize: 18, fontWeight: 'bold' }}>hiSwara</Text>
      <Text style={{ color: '#888' }}>Learn English in Marathi</Text>
    </View>
  )
}

function App() {
  return (
    <View>
      <MyCard />
      <MyCard />
    </View>
  )
}
```

---

**BTS — what React does in memory:**
```
App()    → createElement(div/View, null, [MyCard, MyCard])
MyCard() → createElement(div/View, {...}, [p/Text, p/Text])
MyCard() → createElement(div/View, {...}, [p/Text, p/Text])
         → Virtual DOM tree built
         → Diff against previous tree
         → Only changed nodes update on screen
```

**Rules:**
- Name MUST be uppercase: `MyCard` ✅  `myCard` ❌
- Must return exactly ONE root element
- Pure function — same input = same output

---

## 3. Props

**What:** Data passed into a component. Like function arguments.  
**Laravel analogy:** Blade `@include('card', ['title' => $title])`

---

### 🌐 React Web (Vite)
```tsx
type CardProps = {
  title: string
  subtitle: string
  color?: string
}

function InfoCard({ title, subtitle, color = '#4F46E5' }: CardProps) {
  return (
    <div style={{ padding: 16, borderLeft: `4px solid ${color}` }}>
      <p style={{ fontSize: 16, fontWeight: 600 }}>{title}</p>
      <p style={{ color: '#888' }}>{subtitle}</p>
    </div>
  )
}

function App() {
  return (
    <div style={{ padding: 24 }}>
      <InfoCard title="Daily Word" subtitle="Coming Day 3" />
      <InfoCard title="AI Practice" subtitle="Coming Day 5" color="#10B981" />
    </div>
  )
}

export default App
```

### 📱 React Native (hiSwara)
```tsx
import { View, Text } from 'react-native'

type CardProps = {
  title: string
  subtitle: string
  color?: string
}

function InfoCard({ title, subtitle, color = '#4F46E5' }: CardProps) {
  return (
    <View style={{ padding: 16, borderLeftWidth: 4, borderLeftColor: color }}>
      <Text style={{ fontSize: 16, fontWeight: '600' }}>{title}</Text>
      <Text style={{ color: '#888' }}>{subtitle}</Text>
    </View>
  )
}
```

---

**BTS — props are read-only:**
```
Parent renders → passes props → Child receives → Child CANNOT modify props
If child needs to change something → use STATE (next concept)
Props flow ONE WAY: parent → child. Never reverse.
```

**`children` prop — what's between the tags:**

### 🌐 React Web
```tsx
function Box({ children }: { children: React.ReactNode }) {
  return <div style={{ padding: 16, backgroundColor: '#F5F5FF' }}>{children}</div>
}

<Box>
  <p>Anything here becomes children prop</p>
</Box>
```

### 📱 React Native
```tsx
function Box({ children }: { children: React.ReactNode }) {
  return <View style={{ padding: 16, backgroundColor: '#F5F5FF' }}>{children}</View>
}
```

---

## 4. useState

**What:** A variable React watches. When it changes → component re-renders.

---

### 🌐 React Web (Vite)
```tsx
import { useState } from 'react'

function Counter() {
  const [count, setCount] = useState(0)

  return (
    <div style={{ textAlign: 'center', padding: 32 }}>
      <p style={{ fontSize: 48, fontWeight: 'bold' }}>{count}</p>

      <button
        onClick={() => setCount(count + 1)}
        style={{ backgroundColor: '#4F46E5', color: '#fff', padding: '12px 24px', borderRadius: 10, border: 'none', cursor: 'pointer', marginRight: 8 }}
      >
        Tap me
      </button>

      <button
        onClick={() => setCount(0)}
        style={{ padding: '12px 24px', borderRadius: 10, border: '1px solid #ddd', cursor: 'pointer' }}
      >
        Reset
      </button>
    </div>
  )
}

export default Counter
```

### 📱 React Native (hiSwara)
```tsx
import { useState } from 'react'
import { View, Text, TouchableOpacity } from 'react-native'

function Counter() {
  const [count, setCount] = useState(0)

  return (
    <View style={{ alignItems: 'center', padding: 32 }}>
      <Text style={{ fontSize: 48, fontWeight: 'bold' }}>{count}</Text>

      <TouchableOpacity
        onPress={() => setCount(count + 1)}
        style={{ backgroundColor: '#4F46E5', padding: 16, borderRadius: 10, marginTop: 16 }}
      >
        <Text style={{ color: '#fff' }}>Tap me</Text>
      </TouchableOpacity>

      <TouchableOpacity onPress={() => setCount(0)} style={{ marginTop: 12 }}>
        <Text style={{ color: '#888' }}>Reset</Text>
      </TouchableOpacity>
    </View>
  )
}
```

---

**BTS — what happens on `setCount(count + 1)`:**
```
1. setCount called
2. React schedules re-render
3. Counter() runs again from top
4. useState returns [1, setCount] this time
5. JSX re-renders with count = 1
6. Virtual DOM diff → only the number updates on screen
```

**WRONG — never mutate directly:**
```tsx
count = count + 1      // ❌ React doesn't know, no re-render
setCount(count + 1)    // ✅
```

---

## 5. useEffect

**What:** Runs code AFTER component renders. For: API calls, storage reads, timers.

---

### 🌐 React Web (Vite)
```tsx
import { useState, useEffect } from 'react'

function UserGreeting() {
  const [user, setUser] = useState<string | null>(null)

  useEffect(() => {
    // runs AFTER first render
    setTimeout(() => {
      setUser('Kishor')   // triggers re-render
    }, 1000)
  }, [])  // [] = run once on mount

  return (
    <div style={{ padding: 32, fontSize: 24 }}>
      {user ? `नमस्कार, ${user}` : 'Loading...'}
    </div>
  )
}

export default UserGreeting
```

### 📱 React Native (hiSwara)
```tsx
import { useState, useEffect } from 'react'
import { View, Text } from 'react-native'

function UserGreeting() {
  const [user, setUser] = useState<string | null>(null)

  useEffect(() => {
    setTimeout(() => {
      setUser('Kishor')
    }, 1000)
  }, [])

  return (
    <View style={{ padding: 32 }}>
      <Text style={{ fontSize: 24 }}>
        {user ? `नमस्कार, ${user}` : 'Loading...'}
      </Text>
    </View>
  )
}
```

---

**3 dependency patterns:**
```tsx
useEffect(() => { })          // every render (dangerous)
useEffect(() => { }, [])      // once on mount (most common)
useEffect(() => { }, [userId]) // when userId changes
```

**Cleanup:**
```tsx
useEffect(() => {
  const timer = setInterval(() => console.log('tick'), 1000)
  return () => clearInterval(timer)   // runs when component unmounts
}, [])
```

---

## 6. Event Handling

---

### 🌐 React Web (Vite)
```tsx
import { useState } from 'react'

function LoginForm() {
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')

  const handleSubmit = () => {
    if (!email || !password) { console.log('Empty fields'); return }
    console.log('Submitting:', email)
  }

  return (
    <div style={{ padding: 24, maxWidth: 400 }}>
      <input
        value={email}
        onChange={(e) => setEmail(e.target.value)}
        placeholder="Email"
        type="email"
        style={{ display: 'block', width: '100%', padding: 12, marginBottom: 12, borderRadius: 8, border: '1px solid #ddd' }}
      />
      <input
        value={password}
        onChange={(e) => setPassword(e.target.value)}
        placeholder="Password"
        type="password"
        style={{ display: 'block', width: '100%', padding: 12, marginBottom: 20, borderRadius: 8, border: '1px solid #ddd' }}
      />
      <button
        onClick={handleSubmit}
        style={{ width: '100%', backgroundColor: '#4F46E5', color: '#fff', padding: 14, borderRadius: 10, border: 'none', cursor: 'pointer' }}
      >
        Login
      </button>
    </div>
  )
}

export default LoginForm
```

### 📱 React Native (hiSwara)
```tsx
import { useState } from 'react'
import { View, TextInput, TouchableOpacity, Text } from 'react-native'

function LoginForm() {
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')

  return (
    <View style={{ padding: 24 }}>
      <TextInput
        value={email}
        onChangeText={setEmail}         // ← difference: no e.target.value
        placeholder="Email"
        keyboardType="email-address"
        autoCapitalize="none"
      />
      <TextInput
        value={password}
        onChangeText={setPassword}
        placeholder="Password"
        secureTextEntry
      />
      <TouchableOpacity onPress={handleSubmit}>
        <Text>Login</Text>
      </TouchableOpacity>
    </View>
  )
}
```

---

**Key difference — input event:**
```
Web:    onChange={(e) => setEmail(e.target.value)}   ← event object
Native: onChangeText={setEmail}                       ← direct string value
```

---

## 7. Conditional Rendering

**Same in both Web and Native — only tags differ.**

### 🌐 React Web (Vite)
```tsx
function StatusBadge({ loading, error }: { loading: boolean; error: string | null }) {
  return (
    <div style={{ padding: 16 }}>

      {/* Ternary — one or the other */}
      {loading ? <p>Loading...</p> : <p>Ready</p>}

      {/* && — show only if true */}
      {error && <p style={{ color: 'red' }}>{error}</p>}

    </div>
  )
}

export default function App() {
  return <StatusBadge loading={false} error="Something went wrong" />
}
```

### 📱 React Native (hiSwara)
```tsx
import { View, Text, ActivityIndicator } from 'react-native'

{loading ? <ActivityIndicator color="#4F46E5" /> : <Text>Ready</Text>}
{error && <Text style={{ color: '#EF4444' }}>{error}</Text>}
```

---

## 8. Lists

### 🌐 React Web (Vite)
```tsx
type Word = { id: string; english: string; marathi: string }

const words: Word[] = [
  { id: '1', english: 'Hello', marathi: 'नमस्कार' },
  { id: '2', english: 'Water', marathi: 'पाणी' },
  { id: '3', english: 'Book', marathi: 'पुस्तक' },
]

function WordList() {
  return (
    <div>
      {words.map((item) => (
        <div key={item.id} style={{ padding: 16, borderBottom: '1px solid #eee' }}>
          <p style={{ fontSize: 18, fontWeight: 600 }}>{item.english}</p>
          <p style={{ color: '#888' }}>{item.marathi}</p>
        </div>
      ))}
    </div>
  )
}

export default WordList
```

### 📱 React Native (hiSwara)
```tsx
import { FlatList, View, Text } from 'react-native'

<FlatList
  data={words}
  keyExtractor={(item) => item.id}
  renderItem={({ item }) => (
    <View style={{ padding: 16, borderBottomWidth: 1, borderColor: '#eee' }}>
      <Text style={{ fontSize: 18, fontWeight: '600' }}>{item.english}</Text>
      <Text style={{ color: '#888' }}>{item.marathi}</Text>
    </View>
  )}
/>
```

**Key difference:**
```
Web:    words.map() inside JSX
Native: FlatList with data + renderItem props (virtualized — only renders visible items)
```

---

## 9. API Call Pattern

**Logic identical. Tags differ.**

### 🌐 React Web (Vite)
```tsx
import { useState, useEffect } from 'react'

type User = { id: number; name: string; email: string }

function ProfileScreen() {
  const [user, setUser] = useState<User | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    const fetchUser = async () => {
      try {
        const res = await fetch('http://localhost:5000/auth/me', {
          headers: { Authorization: `Bearer YOUR_TOKEN_HERE` }
        })
        if (!res.ok) throw new Error('Failed')
        const data = await res.json()
        setUser(data.user)
      } catch {
        setError('Could not load profile')
      } finally {
        setLoading(false)
      }
    }
    fetchUser()
  }, [])

  if (loading) return <p>Loading...</p>
  if (error)   return <p style={{ color: 'red' }}>{error}</p>

  return (
    <div style={{ padding: 24 }}>
      <h2>{user?.name}</h2>
      <p style={{ color: '#888' }}>{user?.email}</p>
    </div>
  )
}

export default ProfileScreen
```

### 📱 React Native (hiSwara)
```tsx
import { ActivityIndicator, View, Text } from 'react-native'

// same useState + useEffect + fetch logic above ↑

if (loading) return <ActivityIndicator style={{ flex: 1 }} color="#4F46E5" />
if (error)   return <Text style={{ padding: 24, color: '#EF4444' }}>{error}</Text>

return (
  <View style={{ padding: 24 }}>
    <Text style={{ fontSize: 24, fontWeight: 'bold' }}>{user?.name}</Text>
    <Text style={{ color: '#888' }}>{user?.email}</Text>
  </View>
)
```

**The 3-state pattern — always:**
```
loading: true   → show spinner
error: string   → show error
data: T | null  → show content
```

---

## 10. Navigation

**React Native only — no web equivalent in Vite.**

```tsx
// Three actions used in hiSwara:

navigation.navigate('Register')   // go forward (back button works)
navigation.goBack()               // go back
navigation.reset({                // clear stack (after login/logout)
  index: 0,
  routes: [{ name: 'Home' }]
})
```

**Stack:**
```
Welcome → navigate → Register → reset → Home
Welcome → navigate → Login    → reset → Home
Home    → logout   → reset    → Welcome
```

---

## Tag Cheatsheet

| Purpose | 🌐 Web | 📱 React Native |
|---|---|---|
| Container | `<div>` | `<View>` |
| Text | `<p>`, `<h1>`, `<span>` | `<Text>` |
| Button | `<button onClick>` | `<TouchableOpacity onPress>` |
| Input | `<input onChange={e => set(e.target.value)}>` | `<TextInput onChangeText={set}>` |
| List | `array.map()` | `<FlatList>` |
| Spinner | custom CSS | `<ActivityIndicator>` |
| Image | `<img src>` | `<Image source>` |

---

## Practice Order

1. Test Concepts 2–9 in **Vite** using web tags
2. Each concept: type it yourself, don't copy-paste
3. When comfortable → open hiSwara, swap tags using cheatsheet above
4. **When all 9 feel natural → Step 10 of `current_going.md`**
