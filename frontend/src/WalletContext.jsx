import { createContext, useContext, useEffect, useMemo, useState } from "react";
import { BrowserProvider, getAddress } from "ethers";
import { CHAIN_ID } from "./config";

const WalletContext = createContext(null);

export function WalletProvider({ children }) {
  const [wallets, setWallets] = useState([]);
  const [wallet, setWallet] = useState(null);
  const [address, setAddress] = useState(null);
  const [chainId, setChainId] = useState(null);
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    function announce(event) {
      const item = event.detail;
      if (typeof item?.info?.uuid !== "string" || typeof item.info.name !== "string") return;
      const raw = item.provider;
      if (!raw?.request || !raw.on || !raw.removeListener) return;
      setWallets(list => list.some(entry => entry.info.uuid === item.info.uuid)
        ? list : [...list, item]);
    }
    window.addEventListener("eip6963:announceProvider", announce);
    window.dispatchEvent(new Event("eip6963:requestProvider"));
    return () => window.removeEventListener("eip6963:announceProvider", announce);
  }, []);

  const provider = useMemo(() => {
    if (!wallet) return null;
    return new BrowserProvider(wallet.provider, "any", { cacheTimeout: -1 });
  }, [wallet]);

  function logout() {
    setWallet(null);
    setAddress(null);
    setChainId(null);
    setError("");
  }

  async function connect(item) {
    if (busy) return;
    setBusy(true);
    setError("");
    try {
      const raw = item.provider;
      const accounts = await raw.request({ method: "eth_requestAccounts" });
      if (!accounts[0]) throw new Error("Нет доступного адреса");
      const id = await raw.request({ method: "eth_chainId" });
      setAddress(getAddress(accounts[0]));
      setChainId(Number(id));
      setWallet(item);
    } catch (e) {
      logout();
      setError(e.code === 4001 ? "Подключение отклонено" : "Проверьте расширение и доступ к сайту");
    } finally {
      setBusy(false);
    }
  }

  useEffect(() => {
    if (!wallet) return;
    const raw = wallet.provider;
    function accountsChanged(accounts) {
      if (!accounts[0]) return logout();
      setAddress(getAddress(accounts[0]));
    }
    function chainChanged(id) {
      setChainId(Number(id));
      setError("");
    }
    raw.on("accountsChanged", accountsChanged);
    raw.on("chainChanged", chainChanged);
    raw.on("disconnect", logout);
    return () => {
      raw.removeListener("accountsChanged", accountsChanged);
      raw.removeListener("chainChanged", chainChanged);
      raw.removeListener("disconnect", logout);
    };
  }, [wallet]);

  async function switchNetwork() {
    if (!wallet) return;
    setError("");
    try {
      const raw = wallet.provider;
      await raw.request({
        method: "wallet_switchEthereumChain",
        params: [{ chainId: "0x" + CHAIN_ID.toString(16) }]
      });
      setChainId(Number(await raw.request({ method: "eth_chainId" })));
    } catch {
      setError("Выберите сеть вручную в подключённом кошельке");
    }
  }

  async function getSigner() {
    if (!provider || !address) throw new Error("Подключите кошелёк");
    const id = Number(await provider.send("eth_chainId", []));
    if (id !== CHAIN_ID) throw new Error("Выбрана другая сеть");
    const accounts = await provider.send("eth_accounts", []);
    if (!accounts[0] || getAddress(accounts[0]) !== address) {
      throw new Error("Адрес изменился. Подключитесь заново");
    }
    return provider.getSigner(address);
  }

  const wrongNetwork = Boolean(address) && chainId !== CHAIN_ID;
  const value = {
    wallets, wallet, address, chainId, provider, getSigner, wrongNetwork,
    busy, error, connect, logout, switchNetwork
  };
  return <WalletContext.Provider value={value}>{children}</WalletContext.Provider>;
}

export function useWallet() {
  return useContext(WalletContext);
}
