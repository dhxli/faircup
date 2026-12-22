import { useState } from "react";
import { BrowserProvider, Contract, formatEther } from "ethers";
import factoryAbi from "./abi/TournamentFactory.json";
import tournamentAbi from "./abi/Tournament.json";
import { FACTORY_ADDRESS } from "./config";

const stateNames = ["Регистрация", "Идёт турнир", "Завершён", "Отменён"];

export default function TournamentList() {
  const [tournaments, setTournaments] = useState([]);
  const [error, setError] = useState(null);

  async function load() {
    setError(null);
    try {
      const provider = new BrowserProvider(window.ethereum);
      const factory = new Contract(FACTORY_ADDRESS, factoryAbi, provider);
      const addresses = await factory.getTournaments();
      const list = [];
      for (const address of addresses) {
        const contract = new Contract(address, tournamentAbi, provider);
        const state = await contract.state();
        const entryFee = await contract.entryFee();
        const maxTeams = await contract.maxTeams();
        const teams = await contract.getTeams();
        list.push({
          address: address,
          state: Number(state),
          entryFee: entryFee,
          maxTeams: Number(maxTeams),
          teamsCount: teams.length,
        });
      }
      setTournaments(list);
    } catch (e) {
      setError("Не удалось загрузить список: " + (e.shortMessage || e.message));
    }
  }

  return (
    <div>
      <h2>Список турниров</h2>
      <button onClick={load}>Обновить список</button>
      {error && <p style={{ color: "red" }}>{error}</p>}
      <ul>
        {tournaments.map((item) => (
          <li key={item.address}>
            {item.address}: {stateNames[item.state]}, взнос {formatEther(item.entryFee)} ETH,
            команды {item.teamsCount} из {item.maxTeams}
          </li>
        ))}
      </ul>
    </div>
  );
}