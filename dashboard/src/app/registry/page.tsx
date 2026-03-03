import { loadRegistryIndex } from "@/lib/registry-loader";
import { RegistryBrowser } from "./RegistryBrowser";

export default async function RegistryPage() {
  const data = await loadRegistryIndex();
  return <RegistryBrowser data={data} />;
}
