import { useState, useEffect } from "react";

export function UserGreetings() {
  const [user, setUser] = useState<string | null>(null);

  useEffect(() => {
    // after first render
    setTimeout(() => {
      setUser("Kishor"); // re-render
    }, 1000);
  }, []);

  return (
    <div style={{ padding: 32, fontSize: 24 }}>
      {user ? `नमस्कार, ${user}` : "Loading..."}
    </div>
  );
}
