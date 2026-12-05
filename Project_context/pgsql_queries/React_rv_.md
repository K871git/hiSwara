# React Fundamentals — hiSwara Dev Reference

> JSX already done. This file starts from TSX and builds up to production-ready React Native code.
> Each concept: theory → BTS → code you can test → then next.

---

## 1. TSX vs JSX

| | JSX | TSX |
|---|---|---|
| File | `.jsx` | `.tsx` |
| Language | JavaScript | TypeScript |
| Props checked | ❌ at runtime | ✅ at compile time |
| Errors caught | when app runs | before app runs |

**BTS difference:**
```tsx
// TSX — TypeScript knows `name` must be a string
function Greeting({ name }: { name: string }) {
  return <Text>{name}</Text>
}

<Greeting name={42} />  // ❌ TS error BEFORE compile — wrong type
<Greeting name="Kishor" />  // ✅ 
```

```jsx
// JSX — no type check
function Greeting({ name }) {
  return <Text>{name}</Text>
}

<Greeting name={42} />  // ✅ no error, breaks silently at runtime
```

**Rule:** Always use `.tsx` in hiSwara. Catch bugs at compile, not production.

**Laravel analogy:** JSX = raw PHP with no type hints. TSX = PHP 8 with strict types on.

---

## 2. Components — The Building Block

**What:** A component is a function that returns UI.  
**BTS:** React calls your function, gets back JSX, converts to `createElement()` calls, renders to screen.

```tsx
// Simplest component
function MyCard() {
  return (
    <View style={{ padding: 20, backgroundColor: '#F5F5FF', borderRadius: 12 }}>
      <Text style={{ fontSize: 18, fontWeight: 'bold' }}>hiSwara</Text>
      <Text style={{ color: '#888' }}>Learn English in Marathi</Text>
    </View>
  )
}

// Use it like an HTML tag
function App() {
  return (
    <View>
      <MyCard />
      <MyCard />  {/* reuse = same component, two instances */}
    </View>
  )
}
```

**BTS — what React does in memory:**
```
App()         → createElement(View, null, [MyCard, MyCard])
MyCard()      → createElement(View, {...}, [Text, Text])
MyCard()      → createElement(View, {...}, [Text, Text])
              → Virtual DOM tree built
              → Diff against previous tree
              → Only changed nodes update real screen
```

**Rules:**
- Function name MUST start with uppercase: `MyCard` ✅  `myCard` ❌
- Must return exactly ONE root element (wrap in `<View>` or `<>`)
- Pure function — same input = same output every call

**Test this:** Create a component, use it twice, change the text — see both update from one place.

---

## 3. Props — Passing Data Into Components

**What:** Props = parameters you pass into a component. Like function arguments.  
**Laravel analogy:** Blade `@include('card', ['name' => $name])` → props do the same.

```tsx
// Define what props this component accepts
type CardProps = {
  title: string
  subtitle: string
  color?: string   // ? means optional
}

function InfoCard({ title, subtitle, color = '#4F46E5' }: CardProps) {
  return (
    <View style={{ padding: 16, borderLeftWidth: 4, borderLeftColor: color }}>
      <Text style={{ fontSize: 16, fontWeight: '600' }}>{title}</Text>
      <Text style={{ color: '#888' }}>{subtitle}</Text>
    </View>
  )
}

// Using it — pass data like HTML attributes
function App() {
  return (
    <View style={{ padding: 24 }}>
      <InfoCard title="Daily Word" subtitle="Coming Day 3" />
      <InfoCard title="AI Practice" subtitle="Coming Day 5" color="#10B981" />
    </View>
  )
}
```

**BTS — props are read-only:**
```
Parent renders → passes props object → Child receives it → Child CANNOT modify props
If child needs to change something → it uses STATE (next concept)
```

**Key rules:**
- Props flow ONE WAY: parent → child. Never child → parent directly.
- Never mutate props inside a component.
- `children` is a special prop — it's what you put BETWEEN the tags:

```tsx
function Box({ children }: { children: React.ReactNode }) {
  return <View style={{ padding: 16, backgroundColor: '#F5F5FF' }}>{children}</View>
}

<Box>
  <Text>Anything here becomes `children` prop</Text>
</Box>
```

---

## 4. useState — Local Memory of a Component

**What:** A variable that React watches. When it changes → component re-renders automatically.  
**BTS:** React stores state values in a hidden array tied to the component instance. `useState` returns [current value, setter function].

```tsx
import { useState } from 'react'
import { View, Text, TouchableOpacity } from 'react-native'

function Counter() {
  const [count, setCount] = useState(0)   // initial value = 0

  return (
    <View style={{ alignItems: 'center', padding: 32 }}>
      <Text style={{ fontSize: 48, fontWeight: 'bold' }}>{count}</Text>

      <TouchableOpacity
        onPress={() => setCount(count + 1)}
        style={{ backgroundColor: '#4F46E5', padding: 16, borderRadius: 10, marginTop: 16 }}
      >
        <Text style={{ color: '#fff', fontSize: 16 }}>Tap me</Text>
      </TouchableOpacity>

      <TouchableOpacity onPress={() => setCount(0)} style={{ marginTop: 12 }}>
        <Text style={{ color: '#888' }}>Reset</Text>
      </TouchableOpacity>
    </View>
  )
}
```

**BTS — what happens on `setCount(count + 1)`:**
```
1. setCount called with new value
2. React schedules a re-render of Counter()
3. Counter() runs AGAIN from top
4. useState(0) returns [1, setCount] this time (React remembers)
5. JSX re-renders with count = 1
6. Virtual DOM diff → only the Text node updates on screen
```

**WRONG — never mutate state directly:**
```tsx
count = count + 1      // ❌ React doesn't know this changed, no re-render
setCount(count + 1)    // ✅ React knows, re-renders
```

**Multiple state variables:**
```tsx
const [name, setName] = useState('')
const [loading, setLoading] = useState(false)
const [error, setError] = useState<string | null>(null)
```

**Laravel analogy:** Like a reactive variable — when it changes, the view auto-refreshes. Similar to Livewire's `$this->count++` triggering a re-render.

---

## 5. useEffect — Run Code at the Right Time

**What:** Runs side-effect code AFTER the component renders. Used for: API calls, timers, reading storage.  
**Laravel analogy:** Like a controller's `boot()` or middleware that runs after the route hits.

```tsx
import { useState, useEffect } from 'react'
import { View, Text } from 'react-native'

function UserGreeting() {
  const [user, setUser] = useState<string | null>(null)

  useEffect(() => {
    // This runs AFTER the component first renders
    console.log('Component is on screen now')

    // Simulate fetching user name
    setTimeout(() => {
      setUser('Kishor')   // triggers re-render with name
    }, 1000)

  }, [])  // ← the dependency array — [] means: run ONCE on mount

  return (
    <View style={{ padding: 32 }}>
      <Text style={{ fontSize: 24 }}>
        {user ? `नमस्कार, ${user}` : 'Loading...'}
      </Text>
    </View>
  )
}
```

**The dependency array `[]` — 3 patterns:**

```tsx
useEffect(() => {
  // runs on EVERY render (dangerous, usually wrong)
})

useEffect(() => {
  // runs ONCE — only when component mounts (most common)
}, [])

useEffect(() => {
  // runs when `userId` changes
}, [userId])
```

**BTS — render order:**
```
1. Component function runs → JSX returned → screen updates
2. THEN useEffect runs
3. If useEffect calls setState → component re-renders again
4. useEffect runs again only if dependencies changed
```

**Cleanup — stop timers/subscriptions when component unmounts:**
```tsx
useEffect(() => {
  const timer = setInterval(() => console.log('tick'), 1000)
  
  return () => {
    clearInterval(timer)   // runs when component leaves screen
  }
}, [])
```

---

## 6. Event Handling

**What:** Responding to user actions — taps, text input, scroll.

```tsx
import { useState } from 'react'
import { View, Text, TextInput, TouchableOpacity } from 'react-native'

function LoginForm() {
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')

  const handleSubmit = () => {
    // validate before API call
    if (!email || !password) {
      console.log('Fields empty')
      return
    }
    console.log('Submitting:', email)
  }

  return (
    <View style={{ padding: 24 }}>
      <TextInput
        value={email}
        onChangeText={setEmail}         // fires on every keystroke
        placeholder="Email"
        keyboardType="email-address"
        autoCapitalize="none"
        style={{ borderWidth: 1, borderColor: '#ddd', padding: 12, borderRadius: 8, marginBottom: 12 }}
      />
      <TextInput
        value={password}
        onChangeText={setPassword}
        placeholder="Password"
        secureTextEntry                  // hides characters
        style={{ borderWidth: 1, borderColor: '#ddd', padding: 12, borderRadius: 8, marginBottom: 20 }}
      />
      <TouchableOpacity
        onPress={handleSubmit}
        style={{ backgroundColor: '#4F46E5', padding: 16, borderRadius: 10, alignItems: 'center' }}
      >
        <Text style={{ color: '#fff', fontWeight: '600' }}>Login</Text>
      </TouchableOpacity>
    </View>
  )
}
```

**Key events:**
| Event | Used on | When fires |
|---|---|---|
| `onPress` | TouchableOpacity | tap/click |
| `onChangeText` | TextInput | every keystroke |
| `onFocus` | TextInput | field focused |
| `onBlur` | TextInput | field unfocused |
| `onSubmitEditing` | TextInput | keyboard "Done" |

---

## 7. Conditional Rendering

**What:** Show/hide UI based on state.  
**BTS:** JSX is just JavaScript — you can use ternary operators and `&&` directly inside.

```tsx
function StatusBadge({ loading, error, success }: {
  loading: boolean
  error: string | null
  success: boolean
}) {
  return (
    <View style={{ padding: 16 }}>

      {/* Pattern 1: Ternary — show one or the other */}
      {loading ? (
        <Text style={{ color: '#888' }}>Loading...</Text>
      ) : (
        <Text style={{ color: '#1a1a1a' }}>Ready</Text>
      )}

      {/* Pattern 2: && — show only if condition is true */}
      {error && (
        <Text style={{ color: '#EF4444', marginTop: 8 }}>{error}</Text>
      )}

      {/* Pattern 3: Early return — entire screen conditional */}
      {success && (
        <Text style={{ color: '#10B981', marginTop: 8 }}>Done!</Text>
      )}

    </View>
  )
}
```

**Common hiSwara pattern — loading state on a button:**
```tsx
<TouchableOpacity
  onPress={handleLogin}
  disabled={loading}
  style={[styles.btn, loading && { opacity: 0.6 }]}
>
  {loading
    ? <ActivityIndicator color="#fff" />
    : <Text style={styles.btnText}>Login</Text>
  }
</TouchableOpacity>
```

---

## 8. Lists — FlatList

**What:** Render a list of items efficiently. FlatList only renders what's visible — virtualized.  
**Laravel analogy:** Like `@foreach` in Blade but optimized — not all items in DOM at once.

```tsx
import { FlatList, View, Text } from 'react-native'

type Word = {
  id: string
  english: string
  marathi: string
}

const words: Word[] = [
  { id: '1', english: 'Hello', marathi: 'नमस्कार' },
  { id: '2', english: 'Water', marathi: 'पाणी' },
  { id: '3', english: 'Book', marathi: 'पुस्तक' },
]

function WordList() {
  return (
    <FlatList
      data={words}
      keyExtractor={(item) => item.id}      // unique key per item
      renderItem={({ item }) => (           // what each row looks like
        <View style={{ padding: 16, borderBottomWidth: 1, borderColor: '#eee' }}>
          <Text style={{ fontSize: 18, fontWeight: '600' }}>{item.english}</Text>
          <Text style={{ color: '#888' }}>{item.marathi}</Text>
        </View>
      )}
    />
  )
}
```

**Key rule:** Always provide `keyExtractor`. React uses keys to track which items changed in the Virtual DOM. Without it → full re-render every time.

---

## 9. API Call Pattern (fetch + useState + useEffect)

**What:** The real pattern used in every hiSwara screen.

```tsx
import { useState, useEffect } from 'react'
import { View, Text, ActivityIndicator } from 'react-native'

type User = {
  id: number
  name: string
  email: string
}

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
        if (!res.ok) throw new Error('Failed to fetch')
        const data = await res.json()
        setUser(data.user)
      } catch (err) {
        setError('Could not load profile')
      } finally {
        setLoading(false)
      }
    }

    fetchUser()
  }, [])   // runs once on mount

  if (loading) return <ActivityIndicator style={{ flex: 1 }} color="#4F46E5" />
  if (error)   return <Text style={{ padding: 24, color: '#EF4444' }}>{error}</Text>

  return (
    <View style={{ padding: 24 }}>
      <Text style={{ fontSize: 24, fontWeight: 'bold' }}>{user?.name}</Text>
      <Text style={{ color: '#888' }}>{user?.email}</Text>
    </View>
  )
}
```

**The 3-state pattern — always use this for API calls:**
```
loading: true   → show spinner
error: string   → show error message  
data: T | null  → show content
```

---

## 10. Navigation — How Screens Connect

**What:** React Navigation = Laravel Router. Each screen = a route. Stack Navigator = browser history stack.  
**BTS:** NavigationContainer holds a stack. Each `navigate()` call pushes a new screen onto the stack. `reset()` clears the stack (used after login — can't go "back" to login screen).

```tsx
// Three navigation actions used in hiSwara:

// 1. Go to next screen (back button works)
navigation.navigate('Register')

// 2. Go back to previous screen
navigation.goBack()

// 3. Replace entire stack (login/logout — no back button)
navigation.reset({
  index: 0,
  routes: [{ name: 'Home' }]
})
```

**Stack structure for hiSwara:**
```
Welcome
  ↓ navigate('Register')
Register
  ↓ reset → Home          ← after successful register
  
Welcome
  ↓ navigate('Login')
Login
  ↓ reset → Home          ← after successful login

Home
  ↓ reset → Welcome       ← after logout
```

**Why `navigation` prop works in screens:**
When a screen is registered in `Stack.Navigator`, React Navigation automatically passes `navigation` and `route` as props. That's why you see `{ navigation }: any` in screen components — it's injected by the navigator, not by the parent.

---

## Quick Concept Map

```
Component          = function that returns UI
Props              = inputs to a component (read-only, parent → child)
State (useState)   = component's own memory (triggers re-render when changed)
Effect (useEffect) = run code after render (API calls, storage reads)
Event handlers     = functions that run on user action (onPress, onChangeText)
FlatList           = efficient list rendering
Navigation         = stack of screens, push/pop/reset
```

---

## Test Playground Order

Before touching production files, test each concept in isolation:
1. Make a `TestScreen.tsx` in `frontend/screens/`
2. Add it to App.tsx navigator temporarily
3. Test each concept above one by one
4. Delete `TestScreen.tsx` when confident

**When you can do all 9 concepts above without looking at this file → you're ready for Step 10.**
