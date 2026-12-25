import { useState, useEffect } from "react";
import { BrowserProvider, Contract, ZeroAddress } from "ethers";
import abi from "./abi/Tournament.json";

export default function Bracket({ address, tournament, onReport }) {
  const [rounds, setRounds] = useState([]);
  const [isOrganizer, setIsOrganizer] = useState(false);
  const [error, setError] = useState(null);

  async function load() {
    try {
      const provider = new BrowserProvider(window.ethereum);
      const contract = new Contract(address, abi, provider);
      const organizer = await contract.organizer();
      const accounts = await provider.send("eth_accounts", []);
      setIsOrganizer(accounts.length > 0 && accounts[0].toLowerCase() === organizer.toLowerCase());
      const list = [];
      let matchId = 0;
      for (let size = tournament.maxTeams / 2; size >= 1; size = size / 2) {
        const matches = [];
        for (let i = 0; i < size; i++) {
          const match = await contract.getMatch(matchId);
          matches.push({ id: matchId, teamA: match.teamA, teamB: match.teamB, winner: match.winner });
          matchId++;
        }
        list.push(matches);
      }
      setRounds(list);
    } catch (e) {
      setError("Не удалось загрузить сетку: " + (e.shortMessage || e.message));
    }
  }

  async function report(matchId, winner) {
    if (!window.confirm("Победил " + teamName(winner) + "? Результат нельзя изменить.")) return;
    setError(null);
    try {
      const provider = new BrowserProvider(window.ethereum);
      const signer = await provider.getSigner();
      const contract = new Contract(address, abi, signer);
      const tx = await contract.reportResult(matchId, winner);
      await tx.wait();
      await onReport();
    } catch (e) {
      setError(e.code === "ACTION_REJECTED" ? "Вы отклонили транзакцию" : "Не удалось внести результат: " + (e.shortMessage || e.message));
    }
  }

  function teamName(teamAddress) {
    const team = tournament.teams.find((item) => item.address === teamAddress);
    return team ? team.name : "ожидается";
  }

  function canReport(match) {
    return (
      isOrganizer &&
      tournament.state === 1 &&
      match.winner === ZeroAddress &&
      match.teamA !== ZeroAddress &&
      match.teamB !== ZeroAddress
    );
  }

  useEffect(() => {
    load();
  }, [tournament]);

  return (
    <div className="card">
      <h3>Сетка</h3>
      {error && <p className="error">{error}</p>}
      <div className="bracket">
        {rounds.map((matches, index) => (
          <div className="round" key={index}>
            <h4>{index === rounds.length - 1 ? "Финал" : "Раунд " + (index + 1)}</h4>
            <div className="matches">
              {matches.map((match) => (
                <div className="slot" key={match.id}>
                  <div className="match">
                    {canReport(match) ? (
                      <div>
                        <button onClick={() => report(match.id, match.teamA)}>
                          Победил {teamName(match.teamA)}
                        </button>
                        <button onClick={() => report(match.id, match.teamB)}>
                          Победил {teamName(match.teamB)}
                        </button>
                      </div>
                    ) : (
                      <div>
                        <p className={match.winner !== ZeroAddress && match.winner === match.teamA ? "winner" : ""}>
                          {teamName(match.teamA)}
                        </p>
                        <p className={match.winner !== ZeroAddress && match.winner === match.teamB ? "winner" : ""}>
                          {teamName(match.teamB)}
                        </p>
                      </div>
                    )}
                  </div>
                </div>
              ))}
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}