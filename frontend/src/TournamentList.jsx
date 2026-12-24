import { useState } from "react";
import { BrowserProvider, Contract, formatEther, parseEther } from "ethers";
import factoryAbi from "./abi/TournamentFactory.json";
import tournamentAbi from "./abi/Tournament.json";
import { FACTORY_ADDRESS } from "./config";
import shortAddress from "./shortAddress";

const stateNames = ["Регистрация", "Идёт турнир", "Завершён", "Отменён"];
const stateClasses = ["registration", "active", "finished", "cancelled"];

export default function TournamentList({ onSelect }) {
  const [tournaments, setTournaments] = useState([]);
  const [fee, setFee] = useState("");
  const [deadline, setDeadline] = useState("");
  const [maxTeams, setMaxTeams] = useState("4");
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
        const size = await contract.maxTeams();
        const teams = await contract.getTeams();
        list.push({
          address: address,
          state: Number(state),
          entryFee: entryFee,
          maxTeams: Number(size),
          teamsCount: teams.length,
        });
      }
      setTournaments(list);
    } catch (e) {
      setError("Не удалось загрузить список: " + (e.shortMessage || e.message));
    }
  }

  async function create() {
    setError(null);
    try {
      const provider = new BrowserProvider(window.ethereum);
      const signer = await provider.getSigner();
      const factory = new Contract(FACTORY_ADDRESS, factoryAbi, signer);
      const deadlineSeconds = Math.floor(new Date(deadline).getTime() / 1000);
      const tx = await factory.createTournament(parseEther(fee), deadlineSeconds, Number(maxTeams));
      await tx.wait();
      await load();
    } catch (e) {
      setError(e.code === "ACTION_REJECTED" ? "Вы отклонили транзакцию" : "Не удалось создать турнир: " + (e.shortMessage || e.message));
    }
  }

  return (
    <div>
      <div className="card">
        <h2>Создать турнир</h2>
        <div className="form">
          <label>
            Взнос, ETH
            <input value={fee} onChange={(e) => setFee(e.target.value)} />
          </label>
          <label>
            Срок регистрации
            <input type="datetime-local" value={deadline} onChange={(e) => setDeadline(e.target.value)} />
          </label>
          <label>
            Число команд
            <select value={maxTeams} onChange={(e) => setMaxTeams(e.target.value)}>
              <option value="4">4 команды</option>
              <option value="8">8 команд</option>
              <option value="16">16 команд</option>
            </select>
          </label>
          <button onClick={create}>Создать</button>
        </div>
      </div>
      <div className="card">
        <h2>Список турниров</h2>
        <button onClick={load}>Обновить список</button>
        {error && <p style={{ color: "red" }}>{error}</p>}
        <ul>
          {tournaments.map((item) => (
            <li key={item.address}>
              <button title={item.address} onClick={() => onSelect(item.address)}>
                {shortAddress(item.address)}
              </button>{" "}
              <span className={"badge " + stateClasses[item.state]}>{stateNames[item.state]}</span>{" "}
              взнос {formatEther(item.entryFee)} ETH, команды {item.teamsCount} из {item.maxTeams}
            </li>
          ))}
        </ul>
      </div>
    </div>
  );
}