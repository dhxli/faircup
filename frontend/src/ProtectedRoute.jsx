import { Navigate } from "react-router-dom";
import { useWallet } from "./WalletContext";

export default function ProtectedRoute({ children }) {
  const { address, ready } = useWallet();

  if (!ready) return <p>Загрузка...</p>;
  if (!address) return <Navigate to="/login" replace />;
  return children;
}