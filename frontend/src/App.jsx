import { BrowserRouter, Routes, Route } from "react-router-dom";
import { WalletProvider } from "./WalletContext";
import Header from "./Header";
import ProtectedRoute from "./ProtectedRoute";
import Login from "./Login";
import Home from "./Home";
import CreateTournament from "./CreateTournament";
import Profile from "./Profile";
import Tournaments from "./Tournaments";
import TournamentPage from "./TournamentPage";
import RegisterTeam from "./RegisterTeam";

function App() {
  return (
    <WalletProvider>
      <BrowserRouter basename="/faircup">
        <h1>FairCup</h1>
        <Header />
        <Routes>
          <Route path="/tournaments/:address" element={<ProtectedRoute><TournamentPage /></ProtectedRoute>} />
          <Route path="/tournaments/:address/register" element={<ProtectedRoute><RegisterTeam /></ProtectedRoute>} />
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
