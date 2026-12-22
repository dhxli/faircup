import WalletConnect from "./WalletConnect";
import TournamentList from "./TournamentList";
import TournamentPage from "./TournamentPage";

function App() {
  return (
    <div>
      <h1>FairCup</h1>
      <WalletConnect />
      <TournamentList />
      <TournamentPage />
    </div>
  );
}

export default App;