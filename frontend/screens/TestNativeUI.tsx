import { View, Text } from "react-native";
export default function TestNativeUI() {
  // View is the genral purpose grouping component same as Div
  //  Text is used to display text. text content should be goes inside Text ok
  return (
    <View style={{ padding: 20, backgroundColor: "#F5F5FF", borderRadius: 12 }}>
      <Text style={{ fontSize: 18, fontWeight: "bold" }}>hiSwara</Text>
      <Text style={{ color: "#888" }}>Learn English in Marathi</Text>
    </View>
  );
}
