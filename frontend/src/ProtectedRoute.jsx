import { Fragment } from "react";
import { Navigate, useLocation } from "react-router-dom";
import { useWallet } from "./WalletContext";
import Setup from "./Setup";
import { FACTORY_ADDRESS, NETWORK_NAME, CHAIN_ID } from "./config";

export default function ProtectedRoute({ children }) {
  const { address, chainId, wrongNetwork, switchNetwork, error } = useWallet();
  const location = useLocation();
  if (!address) return <Navigate to="/login" state={{ from: location.pathname }} replace />;
  if (wrongNetwork) {
    return (
      <div className="card">
        <p>Нужна сеть {NETWORK_NAME} ({CHAIN_ID}). Сейчас выбрана сеть {chainId}.</p>
        <button onClick={switchNetwork}>Переключить сеть</button>
        {error && <p className="error">{error}</p>}
      </div>
    );
  }
  if (!FACTORY_ADDRESS) return <Setup key={address} />;
  return <Fragment key={address + "-" + chainId}>{children}</Fragment>;
}
