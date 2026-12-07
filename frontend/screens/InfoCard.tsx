import { Text, View } from "react-native";

type cardProps = {
  title: string;
  subtitle: string;
  color?: string;
};

export default function InfoCard({
  title,
  subtitle,
  color = "#4F46E5",
}: cardProps) {
  return (
    <View style={{ padding: 16, borderLeftWidth: 4, borderLeftColor: color }}>
      <Text style={{ fontSize: 16, fontWeight: "600" }}>{title}</Text>
      <Text style={{ color: "#b92a2a" }}>{subtitle}</Text>
    </View>
  );
}
