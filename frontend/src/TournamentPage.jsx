import { useState, useEffect } from "react";
import { useParams, Link } from "react-router-dom";
import { BrowserProvider, Contract, formatEther } from "ethers";
import abi from "./abi/Tournament.json";
import { useWallet } from "./WalletContext";
import Bracket from "./Bracket";
import Prize from "./Prize";
import shortAddress from "./shortAddress";
import getStatus from "./status";

export default function TournamentPage() {
  const { address } = useParams();
  const { address: account } = useWallet();
  const [tournament, setTournament] = useState(null);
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

  useEffect(() => {
    load();
  }, [address, account]);

  if (error) return <p className="error">{error}</p>;
  if (!tournament) return <p>Загрузка...</p>;

  const status = getStatus(tournament.state, tournament.teams.length, tournament.maxTeams, tournament.deadline);
  const canRegister =
    tournament.state === 0 &&
    tournament.teams.length < tournament.maxTeams &&
    Date.now() < tournament.deadline * 1000;

  return (
    <div className="card">
      <h2 title={address}>Турнир {shortAddress(address)}</h2>
      <p><span className={"badge " + status.className}>{status.text}</span></p>
      <p>Взнос: {formatEther(tournament.entryFee)} ETH</p>
      <p>Регистрация до: {new Date(tournament.deadline * 1000).toLocaleString()}</p>
      <p>Призовой фонд: {formatEther(tournament.prizePool)} ETH</p>
      {canRegister && <p><Link to={"/tournaments/" + address + "/register"}>Зарегистрироваться</Link></p>}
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
    </div>
  );
}