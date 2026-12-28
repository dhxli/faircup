import { useState, useEffect } from "react";
import { BrowserProvider, Contract, formatEther, parseEther } from "ethers";
import abi from "./abi/Tournament.json";
import { useWallet } from "./WalletContext";

const TIMEOUT = 14 * 24 * 60 * 60;

export default function Funds({ address, tournament, onChange }) {
  const { address: account } = useWallet();
  const [amount, setAmount] = useState("");
  const [refund, setRefund] = useState(0n);
  const [message, setMessage] = useState(null);
  const [error, setError] = useState(null);

  async function loadRefund() {
    setRefund(0n);
    if (tournament.state !== 3 || !account) return;
    try {
      const provider = new BrowserProvider(window.ethereum);
      const contract = new Contract(address, abi, provider);
      const events = await contract.queryFilter(contract.filters.RefundWithdrawn(account));
      if (events.length > 0) return;
      const sponsored = await contract.sponsorships(account);
      const isTeam = tournament.teams.some((team) => team.address.toLowerCase() === account.toLowerCase());
      setRefund(sponsored + (isTeam ? tournament.entryFee : 0n));
    } catch (e) {
      setError("Не удалось проверить возврат: " + (e.shortMessage || e.message));
    }
  }

  async function send(method, args, success) {
    setMessage(null);
    setError(null);
    try {
      const provider = new BrowserProvider(window.ethereum);
      const signer = await provider.getSigner();
      const contract = new Contract(address, abi, signer);
      await contract[method].staticCall(...args);
      const tx = await contract[method](...args);
      await tx.wait();
      setMessage(success);
      await onChange();
    } catch (e) {
      if (e.code === "ACTION_REJECTED") {
        setError("Вы отклонили транзакцию");
      } else {
        setError("Не получилось: " + (e.revert?.name || e.shortMessage || e.message));
      }
    }
  }

  function sponsor() {
    setMessage(null);
    let value;
    try {
      value = parseEther(amount.trim());
    } catch {
      setError("Введите сумму обычным числом, например 0.5");
      return;
    }
    if (value <= 0n) {
      setError("Укажите сумму больше нуля");
      return;
    }
    send("sponsor", [{ value: value }], "Спонсорский взнос принят");
  }

  function cancel() {
    if (!window.confirm("Отменить турнир? Это действие нельзя отменить.")) return;
    send("cancel", [], "Турнир отменён");
  }

  useEffect(() => {
    loadRefund();
  }, [tournament, account]);

  const now = Date.now() / 1000;
  const isOrganizer = account && account.toLowerCase() === tournament.organizer.toLowerCase();
  const underfilled = now >= tournament.deadline && tournament.teams.length < tournament.maxTeams;
  const canSponsor = tournament.state === 0 || tournament.state === 1;
  const canCancel =
    (tournament.state === 0 && (isOrganizer || underfilled)) ||
    (tournament.state === 1 && now >= tournament.startTime + TIMEOUT);

  if (tournament.state === 2) return null;

  return (
    <div className="card">
      <h3>{tournament.state === 3 ? "Возврат средств" : "Спонсорство и отмена"}</h3>
      {canSponsor && (
        <div className="form">
          <label>
            Сумма, ETH
            <input value={amount} onChange={(e) => setAmount(e.target.value)} />
          </label>
          <button onClick={sponsor}>Стать спонсором</button>
          {canCancel && (
            <button className="danger" onClick={cancel}>Отменить турнир</button>
          )}
        </div>
      )}
      {tournament.state === 3 && refund > 0n && (
        <button onClick={() => send("withdrawRefund", [], "Средства возвращены")}>
          Вернуть {formatEther(refund)} ETH
        </button>
      )}
      {tournament.state === 3 && refund === 0n && <p>Для этого кошелька нет средств к возврату.</p>}
      {message && <p className="success">{message}</p>}
      {error && <p className="error">{error}</p>}
    </div>
  );
}
