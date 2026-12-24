export default function shortAddress(address) {
  return address.slice(0, 6) + "…" + address.slice(-5);
}