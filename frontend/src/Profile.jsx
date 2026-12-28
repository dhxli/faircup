import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { BrowserProvider, formatEther } from "ethers";
import { useWallet } from "./WalletContext";
import loadProfile from "./loadProfile";
import shortAddress from "./shortAddress";
import "./Profile.css";

function TournamentHistory({ tournaments }) {
  if (!tournaments.length) {
    return <p>Здесь появятся ваши турниры. <Link to="/tournaments">Найти турнир</Link></p>;
  }

  return (
    <div className="profile-history">
      <table>
        <thead>
          <tr>
            <th>Турнир</th>
            <th>Ваша роль</th>
            <th>Статус</th>
            <th>Результат</th>
          </tr>
        </thead>
        <tbody>
          {tournaments.map((item) => (
            <tr key={item.address}>
              <td>
                <Link to={"/tournaments/" + item.address} title={item.address}>
                  {shortAddress(item.address)}
                </Link>
              </td>
              <td>{item.roles.join(", ")}</td>
              <td><span className={"badge " + item.status.className}>{item.status.text}</span></td>
              <td>
                {item.place ? item.place + "-е место" : item.played ? "Без приза" : "—"}
                {item.received > 0n && <div>Получено {formatEther(item.received)} ETH</div>}
                {item.pending > 0n && (
                  <div>
                    <Link to={"/tournaments/" + item.address}>Забрать {formatEther(item.pending)} ETH</Link>
                  </div>
                )}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

function WalletProfile({ address }) {
  const [profile, setProfile] = useState(null);
  const [error, setError] = useState(false);
  const [refresh, setRefresh] = useState(0);

  useEffect(() => {
    let active = true;
    async function load() {
      try {
        const data = await loadProfile(new BrowserProvider(window.ethereum), address);
        if (active) setProfile(data);
      } catch {
        if (active) setError(true);
      }
    }
    load();
    return () => { active = false; };
  }, [address, refresh]);

  function reload() {
    setProfile(null);
    setError(false);
    setRefresh(refresh + 1);
  }

  return (
    <>
      <div className="card">
        <div className="profile-heading">
          <h2>Личный кабинет</h2>
          <button onClick={reload} disabled={!profile && !error}>Обновить</button>
        </div>
        <p>Кошелёк <code>{address}</code></p>
        {error && <p className="error" role="alert">Не удалось загрузить данные. Проверьте подключение к Anvil и нажмите «Обновить».</p>}
        {!profile && !error && <p role="status">Загружаем статистику…</p>}
        {profile && (
          <dl className="profile-stats">
            <div><dt>Сыграно турниров</dt><dd>{profile.played}</dd></div>
            <div><dt>Победы</dt><dd>{profile.wins}</dd></div>
            <div><dt>Призовые места</dt><dd>{profile.podiums}</dd></div>
            <div><dt>Получено призовых</dt><dd>{formatEther(profile.received)} ETH</dd></div>
          </dl>
        )}
      </div>
      {profile && (
        <>
          <div className="card">
            <h3>Мои турниры</h3>
            <TournamentHistory tournaments={profile.tournaments} />
          </div>
          <div className="card">
            <h3>NFT-кубки ({profile.trophies.length})</h3>
            {profile.trophies.length === 0 && <p>На этом кошельке пока нет кубков.</p>}
            {profile.trophies.map((trophy) => <p key={trophy.id}>{trophy.name}</p>)}
          </div>
        </>
      )}
    </>
  );
}

export default function Profile() {
  const { address, wrongNetwork } = useWallet();
  if (wrongNetwork) return <div className="card"><h2>Личный кабинет</h2><p>Статистика доступна в сети Anvil.</p></div>;
  return <WalletProfile key={address} address={address} />;
}
