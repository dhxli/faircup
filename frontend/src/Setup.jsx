import { useState } from "react";
import { useWallet } from "./WalletContext";
import { INVALID_DEPLOYMENT } from "./config";

const storageKey = "faircup.sepolia.factoryTx";

export default function Setup() {
  const { address, provider, getSigner } = useWallet();
  const [hash, setHash] = useState(() => localStorage.getItem(storageKey) || "");
  const [result, setResult] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");

  async function deploy() {
    if (!window.confirm("Создать фабрику в Ethereum Sepolia? Потребуется комиссия в тестовых ETH.")) return;
    setBusy(true);
    setError("");
    try {
      const file = await fetch(import.meta.env.BASE_URL + "factory.hex", { cache: "no-store" });
      const data = (await file.text()).trim();
      if (!file.ok || !/^0x([a-fA-F0-9]{2})+$/.test(data)) throw new Error("Сборка фабрики недоступна");
      const signer = await getSigner();
      const tx = await signer.sendTransaction({ data, chainId: 11155111 });
      setHash(tx.hash);
      localStorage.setItem(storageKey, tx.hash);
    } catch (e) {
      setError(e.code === "ACTION_REJECTED" ? "Отменено в кошельке" : e.shortMessage || e.message);
    } finally {
      setBusy(false);
    }
  }

  async function check() {
    setBusy(true);
    setError("");
    try {
      const receipt = await provider.getTransactionReceipt(hash);
      if (!receipt) throw new Error("Ждём подтверждения. Проверьте статус ещё раз через минуту.");
      if (receipt.status === 0) {
        localStorage.removeItem(storageKey);
        setHash("");
        throw new Error("Сеть отклонила операцию. Проверьте транзакцию в кошельке.");
      }
      if (!receipt.contractAddress) throw new Error("В квитанции нет адреса фабрики");
      setResult(receipt.contractAddress + ":" + receipt.blockNumber);
    } catch (e) {
      setError(e.shortMessage || e.message);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="card">
      <h2>Настройка Ethereum Sepolia</h2>
      {INVALID_DEPLOYMENT ? (
        <p className="error">Проверьте SEPOLIA_DEPLOYMENT в GitHub. Нужен адрес фабрики и номер блока через двоеточие.</p>
      ) : result ? (
        <>
          <p>Фабрика создана. Скопируйте строку целиком.</p>
          <input aria-label="SEPOLIA_DEPLOYMENT" style={{width: "100%"}} readOnly value={result} onFocus={e => e.target.select()} />
          <p>В GitHub откройте Settings → Secrets and variables → Actions → Variables. Сохраните строку в переменной SEPOLIA_DEPLOYMENT.</p>
          <p>В Actions запустите Deploy FairCup to GitHub Pages из main и обновите сайт после публикации.</p>
        </>
      ) : hash ? (
        <>
          <p><a href={"https://sepolia.etherscan.io/tx/" + hash} target="_blank" rel="noreferrer">Транзакция в Etherscan</a></p>
          <button disabled={busy} onClick={check}>Проверить создание</button>
        </>
      ) : (
        <>
          <p>Общая фабрика пока не настроена. Дождитесь публикации организатором.</p>
          <details>
            <summary>Разовая настройка для команды</summary>
            <p>Только один участник создаёт фабрику. Если она уже есть, укажите её адрес и блок в GitHub.</p>
            <p>Тестовый аккаунт <code style={{overflowWrap: "anywhere"}}>{address}</code></p>
            <button disabled={busy} onClick={deploy}>Создать фабрику в Sepolia</button>
          </details>
        </>
      )}
      {busy && <p>Проверьте окно кошелька и дождитесь ответа сети.</p>}
      {error && <p className="error">{error}</p>}
    </div>
  );
}
