import { createContext, useContext, useState, useEffect } from "react";
import { BrowserProvider, formatEther } from "ethers";

const ANVIL_CHAIN_ID = 31337;
const WalletContext = createContext(null);

export function WalletProvider({ children }) {
  const [address, setAddress] = useState(null);
  const [balance, setBalance] = useState(null);
  const [chainId, setChainId] = useState(null);
  const [error, setError] = useState(null);
  const [ready, setReady] = useState(false);

  async function loadAccount(askUser) {
    const provider = new BrowserProvider(window.ethereum);
    const method = askUser ? "eth_requestAccounts" : "eth_accounts";
    const accounts = await provider.send(method, []);
    if (accounts.length === 0) {
      setAddress(null);
      return;
    }
    const wei = await provider.getBalance(accounts[0]);
    const network = await provider.getNetwork();
    setAddress(accounts[0]);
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
      localStorage.removeItem("loggedOut");
    } catch (e) {
      setError("Не удалось подключиться: " + (e.shortMessage || e.message));
    }
  }

  function logout() {
    localStorage.setItem("loggedOut", "yes");
    setAddress(null);
  }

  useEffect(() => {
    if (!window.ethereum) {
      setReady(true);
      return;
    }
    async function refresh() {
      try {
        if (!localStorage.getItem("loggedOut")) {
          await loadAccount(false);
        }
      } finally {
        setReady(true);
      }
    }
    refresh();
    window.ethereum.on("chainChanged", refresh);
    window.ethereum.on("accountsChanged", refresh);
    return () => {
      window.ethereum.removeListener("chainChanged", refresh);
      window.ethereum.removeListener("accountsChanged", refresh);
    };
  }, []);

  const wrongNetwork = address !== null && chainId !== ANVIL_CHAIN_ID;

  return (
    <WalletContext.Provider value={{ address, balance, chainId, wrongNetwork, error, ready, connect, logout }}>
      {children}
    </WalletContext.Provider>
  );
}

export function useWallet() {
  return useContext(WalletContext);
}