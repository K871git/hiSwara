import { useState } from "react";
import { View, Text, TouchableOpacity } from "react-native";

export function Counter() {
  const [count, setCount] = useState(0);

  return (
    <View style={{ alignItems: "center", padding: 32 }}>
      <Text style={{ fontSize: 20, fontWeight: "bold" }}>{count}</Text>

      <TouchableOpacity
        onPress={() => setCount(count + 1)}
        style={{
          backgroundColor: "#4F46E5",
          padding: 16,
          borderRadius: 10,
          marginTop: 16,
        }}
      >
        <Text style={{ color: "#fff" }}>Tap me</Text>
      </TouchableOpacity>
      <TouchableOpacity onPress={() => setCount(0)} style={{ marginTop: 12 }}>
        <Text style={{ color: "#888" }}>Reset</Text>
      </TouchableOpacity>
    </View>
  );
}
