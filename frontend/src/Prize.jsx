import { useState, useEffect } from "react";
import { BrowserProvider, Contract } from "ethers";
import abi from "./abi/Tournament.json";
import trophyAbi from "./abi/TrophyNFT.json";
import shortAddress from "./shortAddress";

export default function Prize({ address, tournament }) {
  const [account, setAccount] = useState("");
  const [trophies, setTrophies] = useState([]);
  const [balance, setBalance] = useState(0);
  const [message, setMessage] = useState(null);
  const [championClaimed, setChampionClaimed] = useState(false);
  const [runnerUpClaimed, setRunnerUpClaimed] = useState(false);

  async function load() {
    try {
      const provider = new BrowserProvider(window.ethereum);
      const accounts = await provider.send("eth_accounts", []);
      setAccount(accounts.length > 0 ? accounts[0].toLowerCase() : "");
      const contract = new Contract(address, abi, provider);
      const championEvents = await contract.queryFilter(contract.filters.PrizeClaimed(tournament.champion));
      setChampionClaimed(championEvents.length > 0);
      const runnerUpEvents = await contract.queryFilter(contract.filters.PrizeClaimed(tournament.runnerUp));
      setRunnerUpClaimed(runnerUpEvents.length > 0);
      const trophy = new Contract(await contract.trophy(), trophyAbi, provider);
      setBalance(Number(await trophy.balanceOf(tournament.champion)));
      const events = await trophy.queryFilter(trophy.filters.Transfer(null, tournament.champion));
      const list = [];
      for (const event of events) {
        const uri = await trophy.tokenURI(event.args.tokenId);
        const metadata = JSON.parse(atob(uri.split(",")[1]));
        list.push({ id: Number(event.args.tokenId), name: metadata.name, description: metadata.description });
      }
      setTrophies(list);
    } catch (e) {
      setMessage("Не удалось загрузить кубок: " + (e.shortMessage || e.message));
    }
  }

  async function claim() {
    setMessage(null);
    try {
      const provider = new BrowserProvider(window.ethereum);
      const signer = await provider.getSigner();
      const contract = new Contract(address, abi, signer);
      await contract.claimPrize.staticCall();
      const tx = await contract.claimPrize();
      await tx.wait();
      setMessage("Приз получен");
      await load();
    } catch (e) {
      if (e.code === "ACTION_REJECTED") {
        setMessage("Вы отклонили транзакцию");
      } else if (e.revert?.name === "PrizeAlreadyClaimed") {
        setMessage("Приз уже получен");
      } else {
        setMessage("Не удалось забрать приз: " + (e.shortMessage || e.message));
      }
    }
  }

  function teamName(teamAddress) {
    const team = tournament.teams.find((item) => item.address === teamAddress);
    return team ? team.name : "";
  }

  useEffect(() => {
    load();
  }, [tournament]);

  const canClaim =
    (account === tournament.champion.toLowerCase() && !championClaimed) ||
    (account === tournament.runnerUp.toLowerCase() && !runnerUpClaimed);

  return (
    <div className="card">
      <h3>Приз</h3>
      <table>
        <thead>
          <tr>
            <th>Место</th>
            <th>Команда</th>
            <th>Адрес</th>
            <th>Приз</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td>Победитель</td>
            <td>{teamName(tournament.champion)}</td>
            <td title={tournament.champion}>{shortAddress(tournament.champion)}</td>
            <td className={championClaimed ? "winner" : ""}>{championClaimed ? "получен" : "не получен"}</td>
          </tr>
          <tr>
            <td>Финалист</td>
            <td>{teamName(tournament.runnerUp)}</td>
            <td title={tournament.runnerUp}>{shortAddress(tournament.runnerUp)}</td>
            <td className={runnerUpClaimed ? "winner" : ""}>{runnerUpClaimed ? "получен" : "не получен"}</td>
          </tr>
        </tbody>
      </table>
      {canClaim && <button onClick={claim}>Забрать приз</button>}
      {message && <p className={message === "Приз получен" ? "success" : "error"}>{message}</p>}
      <p>Кубков у победителя: {balance}</p>
      {trophies.map((item) => (
        <p key={item.id}>
          {item.name}: {item.description}
        </p>
      ))}
    </div>
  );
}