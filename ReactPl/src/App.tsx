import "./App.css";
import Box from "./clear_concepts/Box";
import MyProps from "./clear_concepts/MyProps";
import { Counter } from "./clear_concepts/LetsH";
import { UserGreetings } from "./clear_concepts/UseEffectFn";
function App() {
  return (
    <>
      {/* 
    // Children prop testing
    <Box>
      <h2>This is H2 heading</h2>
      <p>This is passing from App() to the Box component</p>
      <p>This is passing from App() to the Box component</p>
    </Box> */}

    {/* usestate done */}
    {/* <Counter></Counter> */}

    {/* useEffect and useState */}

    <UserGreetings></UserGreetings>
    </>
  );
}

export default App;
