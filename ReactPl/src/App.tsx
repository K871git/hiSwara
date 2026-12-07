import { useState } from "react";
import "./App.css";
import MyCard from "./clear_concepts/MyCard";
function App() {
  const [count, setCount] = useState(0);

  return (
    <>
      <MyCard></MyCard>
    </>
  );
}

export default App;
