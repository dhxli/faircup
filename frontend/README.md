# FairCup: клиент

React-клиент для MetaMask, Rabby и Zerion.

## Ethereum Sepolia на GitHub Pages

1. Откройте [FairCup](https://dhxli.github.io/faircup/) и подключите тестовый кошелёк в Ethereum Sepolia (11155111). Для комиссии нужны [тестовые ETH](https://ethereum.org/developers/docs/networks/#sepolia). Не используйте ключи Anvil.
2. Если фабрики ещё нет, один участник открывает «Разовая настройка для команды» и подтверждает создание фабрики в кошельке. Код для развёртывания собирает GitHub Actions из исходников с оптимизацией. Повторно создавать фабрику для каждого турнира не нужно.
3. Нажмите «Проверить создание» после подтверждения транзакции. Сохраните строку адрес:блок без пробелов. Если вкладку закрыли, найдите в [Sepolia Etherscan](https://sepolia.etherscan.io/) транзакцию создания со статусом Success. Возьмите адрес созданной фабрики и десятичный номер блока.
4. Администратор репозитория открывает Settings → Secrets and variables → Actions → Variables → New repository variable. Имя SEPOLIA_DEPLOYMENT, значение — вся строка. Эти данные публичны. Ключей в репозитории и переменных не должно быть.
5. В Actions выберите Deploy FairCup to GitHub Pages → Run workflow → main. После зелёной галочки обновите сайт. Все пользователи работают с одной фабрикой. Ссылки на турниры содержат # и открываются после обновления страницы.

Для проверки готовой фабрики при сборке вне Actions задайте VITE_SEPOLIA_DEPLOYMENT в том же формате. Для запуска через npm run dev на Sepolia дополнительно задайте VITE_NETWORK=sepolia. Файл factory.hex для первичной публикации создаётся в процессе сборки на GitHub.

## Локальная сеть Anvil

```
npm install
npm run dev
```

Перед запуском клиента должен работать `anvil`, а в MetaMask выбрана сеть Anvil (RPC `http://127.0.0.1:8545`, chainId `31337`).

Фабрика разворачивается из корня проекта, приватный ключ берётся из вывода `anvil`:

```
forge create src/TournamentFactory.sol:TournamentFactory --rpc-url http://127.0.0.1:8545 --private-key КЛЮЧ --broadcast
```

Запишите в файл `.env.development.local` внутри frontend строку `VITE_ANVIL_FACTORY=адрес`, подставив адрес из `Deployed to`.