import { useState, useEffect } from "react";
import { BrowserProvider, formatEther } from "ethers";
import shortAddress from "./shortAddress";

const ANVIL_CHAIN_ID = 31337;

export default function WalletConnect() {
  const [address, setAddress] = useState(null);
  const [balance, setBalance] = useState(null);
  const [chainId, setChainId] = useState(null);
  const [error, setError] = useState(null);

  async function loadAccount(askUser) {
    const provider = new BrowserProvider(window.ethereum);
    const method = askUser ? "eth_requestAccounts" : "eth_accounts";
    const accounts = await provider.send(method, []);
    if (accounts.length === 0) {
      setAddress(null);
      return;
    }
    const addr = accounts[0];
    const wei = await provider.getBalance(addr);
    const network = await provider.getNetwork();
    setAddress(addr);
    setBalance(formatEther(wei));
    setChainId(Number(network.chainId));
  }

  async function connect() {
    setError(null);
    if (!window.ethereum) {
      setError("MetaMask не найден. Установите расширение.");
      return;
    }
    try {
      await loadAccount(true);
    } catch (e) {
      setError("Не удалось подключиться: " + (e.shortMessage || e.message));
    }
  }

  useEffect(() => {
    if (!window.ethereum) return;
    const refresh = () => loadAccount(false).catch(() => {});
    refresh();
    window.ethereum.on("chainChanged", refresh);
    window.ethereum.on("accountsChanged", refresh);
    return () => {
      window.ethereum.removeListener("chainChanged", refresh);
      window.ethereum.removeListener("accountsChanged", refresh);
    };
  }, []);

  return (
    <div className="card">
      {!address && <button onClick={connect}>Подключить кошелёк</button>}
      {error && <p style={{ color: "red" }}>{error}</p>}
      {address && (
        <div>
          <p title={address}>Адрес: {shortAddress(address)}</p>
          <p>Баланс: {balance} ETH</p>
          {chainId !== ANVIL_CHAIN_ID && (
            <p style={{ color: "orange" }}>
              Выбрана не та сеть (chainId {chainId}). Переключитесь на Anvil (31337).
            </p>
          )}
        </div>
      )}
    </div>
  );
}