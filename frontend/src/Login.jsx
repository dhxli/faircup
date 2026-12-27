import { Navigate } from "react-router-dom";
import { useWallet } from "./WalletContext";

export default function Login() {
  const { address, error, connect } = useWallet();

  if (address) return <Navigate to="/" replace />;

  return (
    <div className="card">
      <h2>Вход</h2>
      <p>Вход выполняется подключением кошелька MetaMask. Логин и пароль не нужны.</p>
      <button onClick={connect}>Подключить кошелёк</button>
      {error && <p className="error">{error}</p>}
    </div>
  );
}