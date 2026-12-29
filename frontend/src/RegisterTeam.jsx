import { useState, useEffect } from "react";
import { useParams, useNavigate } from "react-router-dom";
import { Contract, formatEther } from "ethers";
import abi from "./abi/Tournament.json";
import { useWallet } from "./WalletContext";

export default function RegisterTeam() {
  const { address } = useParams();
  const { address: account, provider, getSigner } = useWallet();
  const navigate = useNavigate();
  const [info, setInfo] = useState(null);
  const [teamName, setTeamName] = useState("");
  const [error, setError] = useState(null);

  async function load() {
    try {
      const contract = new Contract(address, abi, provider);
      const entryFee = await contract.entryFee();
      const deadline = await contract.registrationDeadline();
      setInfo({ entryFee: entryFee, deadline: Number(deadline) });
    } catch (e) {
      setError("Не удалось загрузить турнир: " + (e.shortMessage || e.message));
    }
  }

  async function register() {
    setError(null);
    try {
      const signer = await getSigner();
      const contract = new Contract(address, abi, signer);
      await contract.register.staticCall(teamName, { value: info.entryFee });
      const tx = await contract.register(teamName, { value: info.entryFee });
      await tx.wait();
      navigate("/tournaments/" + address);
    } catch (e) {
      if (e.code === "ACTION_REJECTED") {
        setError("Вы отклонили транзакцию");
      } else if (e.revert?.name === "AlreadyRegistered") {
        setError("Вы уже зарегистрированы в этом турнире");
      } else if (e.revert?.name === "RegistrationClosed") {
        setError("Регистрация закрыта");
      } else {
        setError("Не удалось зарегистрироваться: " + (e.shortMessage || e.message));
      }
    }
  }

  useEffect(() => {
    if (account) load();
  }, [address, account]);

  return (
    <div className="card">
      <h2>Регистрация команды</h2>
      {error && <p className="error">{error}</p>}
      {info && (
        <div>
          <p>Взнос: {formatEther(info.entryFee)} ETH</p>
          <p>Регистрация до: {new Date(info.deadline * 1000).toLocaleString()}</p>
          <div className="form">
            <label>
              Название команды
              <input value={teamName} onChange={(e) => setTeamName(e.target.value)} />
            </label>
            <button onClick={register}>Зарегистрироваться</button>
          </div>
        </div>
      )}
    </div>
  );
}
