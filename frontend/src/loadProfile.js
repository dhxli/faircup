import { eventsFor } from "./events";
import { Contract, getAddress } from "ethers";
import factoryAbi from "./abi/TournamentFactory.json";
import tournamentAbi from "./abi/Tournament.json";
import trophyAbi from "./abi/TrophyNFT.json";
import { FACTORY_ADDRESS } from "./config";
import getStatus from "./status";

export async function loadTrophies(trophy, account) {
  const transfers = await eventsFor(trophy, trophy.filters.Transfer(null, account));
  const ids = new Set(transfers.map((event) => event.args.tokenId));
  const trophies = [];

  for (const id of ids) {
    if (await trophy.ownerOf(id) !== account) continue;
    const uri = await trophy.tokenURI(id);
    const metadata = JSON.parse(atob(uri.split(",")[1]));
    trophies.push({ id: id.toString(), name: metadata.name, description: metadata.description });
  }

  return trophies;
}

async function loadTournament(contract, account) {
  const [organizer, teams, donations] = await Promise.all([
    contract.organizer(),
    contract.getTeams(),
    eventsFor(contract, contract.filters.Sponsored(account)),
  ]);

  const captain = teams.includes(account);
  const roles = [];
  if (organizer === account) roles.push("Организатор");
  if (captain) roles.push("Капитан");
  if (donations.length) roles.push("Спонсор");
  if (!roles.length) return null;

  const [state, maxTeams, deadline] = await Promise.all([
    contract.state(),
    contract.maxTeams(),
    contract.registrationDeadline(),
  ]);

  const item = {
    address: contract.target,
    roles,
    status: getStatus(Number(state), teams.length, Number(maxTeams), Number(deadline)),
    played: captain && state === 2n,
    place: null,
    received: 0n,
    pending: 0n,
  };

  if (!item.played) return item;
  const [champion, runnerUp] = await Promise.all([contract.champion(), contract.runnerUp()]);
  if (account !== champion && account !== runnerUp) return item;

  item.place = account === champion ? 1 : 2;
  const claims = await eventsFor(contract, contract.filters.PrizeClaimed(account));
  if (claims.length) {
    item.received = claims[0].args.amount;
  } else {
    const pool = await contract.prizePool();
    const firstPrize = pool * 70n / 100n;
    item.pending = item.place === 1 ? firstPrize : pool - firstPrize;
  }
  return item;
}

export default async function loadProfile(provider, address) {
  const account = getAddress(address);
  const factory = new Contract(FACTORY_ADDRESS, factoryAbi, provider);
  const [addresses, trophyAddress] = await Promise.all([factory.getTournaments(), factory.trophy()]);
  const trophy = new Contract(trophyAddress, trophyAbi, provider);
  const tournaments = [];

  for (const target of addresses) {
    const contract = new Contract(target, tournamentAbi, provider);
    const item = await loadTournament(contract, account);
    if (item) tournaments.push(item);
  }

  return {
    tournaments: tournaments.reverse(),
    played: tournaments.filter((item) => item.played).length,
    wins: tournaments.filter((item) => item.place === 1).length,
    podiums: tournaments.filter((item) => item.place !== null).length,
    received: tournaments.reduce((sum, item) => sum + item.received, 0n),
    trophies: await loadTrophies(trophy, account),
  };
}
