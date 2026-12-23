import { useState } from "react";
import WalletConnect from "./WalletConnect";
import TournamentList from "./TournamentList";
import TournamentPage from "./TournamentPage";

function App() {
  const [selected, setSelected] = useState("");

  return (
    <div>
      <h1>FairCup</h1>
      <WalletConnect />
      <TournamentList onSelect={setSelected} />
      <TournamentPage key={selected} initialAddress={selected} />
    </div>
  );
}

export default App;