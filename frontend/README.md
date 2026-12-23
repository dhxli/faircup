# FairCup: клиент

React-клиент для контрактов FairCup (MetaMask, локальная сеть Anvil).

```
npm install
npm run dev
```

Перед запуском клиента должен работать `anvil`, а в MetaMask выбрана сеть Anvil (RPC `http://127.0.0.1:8545`, chainId `31337`).

Фабрика разворачивается из корня проекта, приватный ключ берётся из вывода `anvil`:

```
forge create src/TournamentFactory.sol:TournamentFactory --rpc-url http://127.0.0.1:8545 --private-key КЛЮЧ --broadcast
```

Адрес из строки `Deployed to` нужно записать в `src/config.js`.