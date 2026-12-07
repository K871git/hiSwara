import type React from "react";

export default function Box({ children }: { children: React.ReactNode }) {
  return (
    <div style={{ padding: 16,color:'black', backgroundColor: "#c8bffa" }}>{children}</div>
  );
}
