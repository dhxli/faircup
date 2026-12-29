import { isAddress, ZeroAddress } from "ethers";

const sepolia = import.meta.env.PROD || import.meta.env.VITE_NETWORK === "sepolia";
const deployment = import.meta.env.VITE_SEPOLIA_DEPLOYMENT?.trim() || "";
const [factory, block] = deployment.split(":");
const anvilFactory = import.meta.env.VITE_ANVIL_FACTORY || "0x5FbDB2315678afecb367f032d93F642f64180aa3";
const valid = isAddress(factory) && factory !== ZeroAddress &&
  /^[1-9]\d*$/.test(block) && Number.isSafeInteger(Number(block)) &&
  deployment === factory + ":" + block;

export const CHAIN_ID = sepolia ? 11155111 : 31337;
export const NETWORK_NAME = sepolia ? "Sepolia" : "Anvil";
export const FACTORY_ADDRESS = sepolia ? (valid ? factory : null) : anvilFactory;
export const FROM_BLOCK = sepolia ? Number(block) : 0;
export const INVALID_DEPLOYMENT = sepolia && Boolean(deployment) && !valid;
