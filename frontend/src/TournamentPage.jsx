import { useState, useEffect } from "react";
import { BrowserProvider, Contract, formatEther } from "ethers";
import abi from "./abi/Tournament.json";
import Bracket from "./Bracket";
import Prize from "./Prize";
import shortAddress from "./shortAddress";

const stateNames = ["Регистрация", "Идёт турнир", "Завершён", "Отменён"];

export default function TournamentPage({ initialAddress }) {
  const [address, setAddress] = useState(initialAddress);
  const [tournament, setTournament] = useState(null);
  const [teamName, setTeamName] = useState("");
  const [error, setError] = useState(null);

  async function load() {
    setError(null);
    try {
      const provider = new BrowserProvider(window.ethereum);
      const contract = new Contract(address, abi, provider);
      const state = await contract.state();
      const entryFee = await contract.entryFee();
      const deadline = await contract.registrationDeadline();
      const prizePool = await contract.prizePool();
      const maxTeams = await contract.maxTeams();
      const champion = await contract.champion();
      const runnerUp = await contract.runnerUp();
      const teamAddresses = await contract.getTeams();
      const teams = [];
      for (const teamAddress of teamAddresses) {
        const name = await contract.teamNames(teamAddress);
        teams.push({ address: teamAddress, name: name });
      }
      setTournament({
        state: Number(state),
        entryFee: entryFee,
        deadline: Number(deadline),
        prizePool: prizePool,
        maxTeams: Number(maxTeams),
        champion: champion,
        runnerUp: runnerUp,
        teams: teams,
      });
    } catch (e) {
      setTournament(null);
      setError("Не удалось загрузить турнир: " + (e.shortMessage || e.message));
    }
  }

  async function register() {
    setError(null);
    try {
      const provider = new BrowserProvider(window.ethereum);
      const signer = await provider.getSigner();
      const contract = new Contract(address, abi, signer);
      const tx = await contract.register(teamName, { value: tournament.entryFee });
      await tx.wait();
      setTeamName("");
      await load();
    } catch (e) {
      setError(e.code === "ACTION_REJECTED" ? "Вы отклонили транзакцию" : "Не удалось зарегистрироваться: " + (e.shortMessage || e.message));
    }
  }

  useEffect(() => {
    if (initialAddress) load();
  }, []);

  return (
    <div className="card">
      <h2>Турнир</h2>
      <input
        value={address}
        onChange={(e) => setAddress(e.target.value)}
        placeholder="Адрес контракта Tournament"
        size={46}
      />
      <button onClick={load}>Загрузить</button>
      {error && <p style={{ color: "red" }}>{error}</p>}
      {tournament && (
        <div>
          <p>Состояние: {stateNames[tournament.state]}</p>
          <p>Взнос: {formatEther(tournament.entryFee)} ETH</p>
          <p>Регистрация до: {new Date(tournament.deadline * 1000).toLocaleString()}</p>
          <p>Призовой фонд: {formatEther(tournament.prizePool)} ETH</p>
          {tournament.state === 2 && (
            <div>
              <p title={tournament.champion}>Победитель: {shortAddress(tournament.champion)}</p>
              <p title={tournament.runnerUp}>Финалист: {shortAddress(tournament.runnerUp)}</p>
            </div>
          )}
          {tournament.state === 2 && <Prize address={address} tournament={tournament} />}
          <p>Команды ({tournament.teams.length} из {tournament.maxTeams}):</p>
          <table>
            <thead>
              <tr>
                <th>Название</th>
                <th>Адрес</th>
              </tr>
            </thead>
            <tbody>
              {tournament.teams.map((team) => (
                <tr key={team.address}>
                  <td>{team.name}</td>
                  <td title={team.address}>{shortAddress(team.address)}</td>
                </tr>
              ))}
            </tbody>
          </table>
          {(tournament.state === 1 || tournament.state === 2) && (
            <Bracket address={address} tournament={tournament} onReport={load} />
          )}
          {tournament.state === 0 && (
            <div>
              <input
                value={teamName}
                onChange={(e) => setTeamName(e.target.value)}
                placeholder="Название команды"
              />
              <button onClick={register}>Зарегистрироваться</button>
            </div>
          )}
        </div>
      )}
    </div>
  );
}