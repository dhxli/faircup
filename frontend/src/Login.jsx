import { Navigate, useLocation } from "react-router-dom";
import { useWallet } from "./WalletContext";

export default function Login() {
  const { address, wallets, busy, error, connect } = useWallet();
  const location = useLocation();
  const target = location.state?.from ?? "/";
  if (address) return <Navigate to={target} replace />;
  return (
    <div className="card">
      <h2>Выберите кошелёк</h2>
      {!wallets.length && <p>Включите расширение MetaMask, Zerion или Rabby и обновите страницу.</p>}
      {wallets.map(wallet => (
        <p key={wallet.info.uuid}>
          <button type="button" disabled={busy} onClick={() => connect(wallet)}>
            {wallet.info.name}
          </button>
        </p>
      ))}
      {busy && <p>Подтвердите подключение в расширении</p>}
      {error && <p className="error">{error}</p>}
    </div>
  );
}
