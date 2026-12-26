import { useState } from "react";
import { BrowserRouter, Routes, Route } from "react-router-dom";
import { WalletProvider } from "./WalletContext";
import Header from "./Header";
import ProtectedRoute from "./ProtectedRoute";
import Login from "./Login";
import Home from "./Home";
import CreateTournament from "./CreateTournament";
import Profile from "./Profile";
import TournamentList from "./TournamentList";
import TournamentPage from "./TournamentPage";

function Tournaments() {
  const [selected, setSelected] = useState("");

  return (
    <div>
      <TournamentList onSelect={setSelected} />
      <TournamentPage key={selected} initialAddress={selected} />
    </div>
  );
}

function App() {
  return (
    <WalletProvider>
      <BrowserRouter>
        <h1>FairCup</h1>
        <Header />
        <Routes>
          <Route path="/login" element={<Login />} />
          <Route path="/" element={<ProtectedRoute><Home /></ProtectedRoute>} />
          <Route path="/tournaments" element={<ProtectedRoute><Tournaments /></ProtectedRoute>} />
          <Route path="/tournaments/new" element={<ProtectedRoute><CreateTournament /></ProtectedRoute>} />
          <Route path="/profile" element={<ProtectedRoute><Profile /></ProtectedRoute>} />
        </Routes>
      </BrowserRouter>
    </WalletProvider>
  );
}

export default App;