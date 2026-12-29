import { FROM_BLOCK } from "./config";

export async function eventsFor(contract, filter) {
  const end = Number(await contract.runner.send("eth_blockNumber", []));
  if (!Number.isSafeInteger(FROM_BLOCK) || FROM_BLOCK < 0 ||
      !Number.isSafeInteger(end) || end < FROM_BLOCK) {
    throw new Error("Проверьте сеть и блок создания фабрики");
  }
  const logs = [];
  const step = 1000;
  for (let from = FROM_BLOCK; from <= end; from += step) {
    const to = Math.min(end, from + step - 1);
    const part = await contract.queryFilter(filter, from, to);
    logs.push(...part);
  }
  return logs;
}
