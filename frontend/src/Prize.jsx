import { useState, useEffect } from "react";
import { BrowserProvider, Contract } from "ethers";
import abi from "./abi/Tournament.json";
import trophyAbi from "./abi/TrophyNFT.json";

export default function Prize({ address, tournament }) {
  const [account, setAccount] = useState("");
  const [trophies, setTrophies] = useState([]);
  const [balance, setBalance] = useState(0);
  const [message, setMessage] = useState(null);

  async function load() {
    try {
      const provider = new BrowserProvider(window.ethereum);
      const accounts = await provider.send("eth_accounts", []);
      setAccount(accounts.length > 0 ? accounts[0].toLowerCase() : "");
      const contract = new Contract(address, abi, provider);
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

  useEffect(() => {
    load();
  }, [tournament]);

  const isFinalist =
    account === tournament.champion.toLowerCase() || account === tournament.runnerUp.toLowerCase();

  return (
    <div className="card">
      <h3>Приз</h3>
      {isFinalist && <button onClick={claim}>Забрать приз</button>}
      {message && <p>{message}</p>}
      <p>Кубков у победителя: {balance}</p>
      {trophies.map((item) => (
        <p key={item.id}>
          {item.name}: {item.description}
        </p>
      ))}
    </div>
  );
}