import { useWallet } from "./WalletContext";
import { useState, useEffect } from "react";
import { Link } from "react-router-dom";
import { Contract, formatEther } from "ethers";
import factoryAbi from "./abi/TournamentFactory.json";
import tournamentAbi from "./abi/Tournament.json";
import { FACTORY_ADDRESS } from "./config";
import shortAddress from "./shortAddress";
import getStatus from "./status";

export default function Tournaments() {
  const { provider } = useWallet();
  const [tournaments, setTournaments] = useState([]);
  const [error, setError] = useState(null);

  async function load() {
    setError(null);
    try {
      const factory = new Contract(FACTORY_ADDRESS, factoryAbi, provider);
      const addresses = await factory.getTournaments();
      const list = [];
      for (const address of addresses) {
        const contract = new Contract(address, tournamentAbi, provider);
        const state = await contract.state();
        const entryFee = await contract.entryFee();
        const startTime = await contract.startTime();
        const deadline = await contract.registrationDeadline();
        const maxTeams = await contract.maxTeams();
        const teams = await contract.getTeams();
        list.push({
          address: address,
          entryFee: entryFee,
          startTime: Number(startTime),
          deadline: Number(deadline),
          maxTeams: Number(maxTeams),
          teamsCount: teams.length,
          status: getStatus(Number(state), teams.length, Number(maxTeams), Number(deadline)),
        });
      }
      setTournaments(list);
    } catch (e) {
      setError("Не удалось загрузить список: " + (e.shortMessage || e.message));
    }
  }

  useEffect(() => {
    load();
  }, []);

  return (
    <div className="card">
      <h2>Турниры</h2>
      <p><Link to="/tournaments/new">Создать турнир</Link></p>
      {error && <p className="error">{error}</p>}
      <table>
        <thead>
          <tr>
            <th>Адрес</th>
            <th>Статус</th>
            <th>Начало</th>
            <th>Конец регистрации</th>
            <th>Взнос, ETH</th>
            <th>Команды</th>
          </tr>
        </thead>
        <tbody>
          {tournaments.map((item) => (
            <tr key={item.address}>
              <td title={item.address}>
                <Link to={"/tournaments/" + item.address}>{shortAddress(item.address)}</Link>
              </td>
              <td><span className={"badge " + item.status.className}>{item.status.text}</span></td>
              <td>{new Date(item.startTime * 1000).toLocaleString()}</td>
              <td>{new Date(item.deadline * 1000).toLocaleString()}</td>
              <td>{formatEther(item.entryFee)}</td>
              <td>{item.teamsCount} из {item.maxTeams}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
