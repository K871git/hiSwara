import { useState, useEffect } from "react";

export function Counter() {
  const [count, setCount] = useState(0);

  return (
    <div style={{ textAlign: "center", padding: 32 }}>
      <p style={{ fontSize: 20, fontWeight: "bold" }}>{count}</p>

      <button
        onClick={() => setCount(count + 1)}
        style={{
          backgroundColor: "#4F46E5",
          color: "#fff",
          padding: "12px 24px",
          borderRadius: 10,
          border: "none",
          cursor: "pointer",
          marginRight: 8,
        }}
      >
        Tap Me.!
      </button>
      <button
        onClick={() => setCount(0)}
        style={{
          padding: "12px 24px",
          borderRadius: 10,
          border: "1px solid #ddd",
          cursor: "pointer",
        }}
      >
        Reset
      </button>
    </div>
  );
}
