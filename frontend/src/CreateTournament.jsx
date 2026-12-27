import { useState } from "react";
import { useNavigate } from "react-router-dom";
import { BrowserProvider, Contract, parseEther } from "ethers";
import factoryAbi from "./abi/TournamentFactory.json";
import { FACTORY_ADDRESS } from "./config";

function localDateTime(timestamp) {
  const date = new Date(timestamp);
  date.setMinutes(date.getMinutes() - date.getTimezoneOffset());
  return date.toISOString().slice(0, 16);
}

export default function CreateTournament() {
  const navigate = useNavigate();
  const [entryFee, setEntryFee] = useState("0.01");
  const [startTime, setStartTime] = useState(
    localDateTime(Date.now() + 4 * 60 * 60 * 1000)
  );
  const [maxTeams, setMaxTeams] = useState("4");
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(false);

  async function handleSubmit(event) {
    event.preventDefault();
    setError("");

    const timestamp = Math.floor(new Date(startTime).getTime() / 1000);

    if (!entryFee || Number(entryFee) < 0) {
      setError("Укажите корректный вступительный взнос.");
      return;
    }

    if (!Number.isFinite(timestamp) || timestamp <= Date.now() / 1000 + 3 * 60 * 60) {
      setError("Начало турнира должно быть минимум через 3 часа.");
      return;
    }

    try {
      setLoading(true);
      const provider = new BrowserProvider(window.ethereum);
      const signer = await provider.getSigner();
      const factory = new Contract(FACTORY_ADDRESS, factoryAbi, signer);

      const tx = await factory.createTournament(
        parseEther(entryFee),
        timestamp,
        Number(maxTeams)
      );
      const receipt = await tx.wait();

      let tournamentAddress;

      for (const log of receipt.logs) {
        try {
          const parsed = factory.interface.parseLog(log);
          if (parsed && parsed.name === "TournamentCreated") {
            tournamentAddress = parsed.args.tournament;
            break;
          }
        } catch {}
      }

      if (!tournamentAddress) {
        const tournaments = await factory.getTournaments();
        tournamentAddress = tournaments[tournaments.length - 1];
      }

      if (!tournamentAddress) {
        throw new Error("Транзакция прошла, но адрес турнира не найден.");
      }

      navigate("/tournaments/" + tournamentAddress);
    } catch (e) {
      if (e.code === "ACTION_REJECTED") {
        setError("Транзакция отклонена в MetaMask.");
      } else {
        setError(e.shortMessage || e.reason || e.message || "Не удалось создать турнир.");
      }
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="card">
      <h2>Создание турнира</h2>
      <form onSubmit={handleSubmit}>
        <label>
          Вступительный взнос, ETH
          <input
            type="number"
            min="0"
            step="0.001"
            value={entryFee}
            onChange={(e) => setEntryFee(e.target.value)}
            required
          />
        </label>

        <label>
          Время начала
          <input
            type="datetime-local"
            min={localDateTime(Date.now() + 3 * 60 * 60 * 1000)}
            value={startTime}
            onChange={(e) => setStartTime(e.target.value)}
            required
          />
        </label>

        <p>Регистрация закроется за 3 часа до начала турнира.</p>

        <label>
          Максимум команд
          <select value={maxTeams} onChange={(e) => setMaxTeams(e.target.value)}>
            <option value="4">4</option>
            <option value="8">8</option>
            <option value="16">16</option>
          </select>
        </label>

        {error && <p className="error">{error}</p>}

        <button type="submit" disabled={loading}>
          {loading ? "Создание..." : "Создать турнир"}
        </button>
      </form>
    </div>
  );
}
