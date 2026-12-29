import { NavLink } from "react-router-dom";
import { useWallet } from "./WalletContext";
import shortAddress from "./shortAddress";

export default function Header() {
  const { address, chainId, wallet, logout } = useWallet();
  return (
    <div className="card">
      <nav className="header">
        <NavLink to="/" end>Главная</NavLink>
        <NavLink to="/tournaments">Турниры</NavLink>
        <NavLink to="/profile">Личный кабинет</NavLink>
        {address && (
          <div className="account">
            <span title={address}>{wallet.info.name} · {shortAddress(address)} · {chainId}</span>
            <button onClick={logout}>Выйти</button>
          </div>
        )}
      </nav>
    </div>
  );
}
