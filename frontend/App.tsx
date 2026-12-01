import { useEffect, useState } from "react";
import { StyleSheet, Text, View, ActivityIndicator } from "react-native";

export default function App() {
  const [status, setStatus] = useState("Connecting to backend...");
  const [dbStatus, setDbStatus] = useState("");
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    fetch("http://localhost:5000/health")
      .then((res) => res.json())
      .then((data) => {
        setStatus(data.status);
        setDbStatus(data.database);
        setLoading(false);
      })
      .catch(() => {
        setStatus("Backend not reachable");
        setDbStatus("");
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
            <Text
              style={[
                styles.statusText,
                dbStatus === "connected" ? styles.green : styles.red,
              ]}
            >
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
    backgroundColor: "#fff",
    alignItems: "center",
    justifyContent: "center",
    padding: 24,
  },
  title: {
    fontSize: 40,
    fontWeight: "bold",
    color: "#4F46E5",
    marginBottom: 8,
  },
  tagline: {
    fontSize: 14,
    color: "#888",
    marginBottom: 32,
    textAlign: "center",
  },
  loader: {
    marginTop: 16,
  },
  statusBox: {
    backgroundColor: "#F5F5FF",
    borderRadius: 12,
    padding: 20,
    alignItems: "center",
    gap: 8,
  },
  statusText: {
    fontSize: 15,
    color: "#333",
  },
  green: {
    color: "#16a34a",
    fontWeight: "600",
  },
  red: {
    color: "#dc2626",
    fontWeight: "600",
  },
});
