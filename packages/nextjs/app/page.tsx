"use client";

import { useState } from "react";
import { Address } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldWriteContract, useScaffoldEventHistory } from "~~/hooks/scaffold-eth";

const RELAY_ADDRESS = "0x05De3bcD691Db6803749eFB3ED4A6a898C81A827";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const [msg, setMsg] = useState("");
  const { data: totalRelayed } = useScaffoldReadContract({ contractName: "CLAWDRelay", functionName: "totalRelayed" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDRelay", functionName: "totalBurned" });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, RELAY_ADDRESS] });
  const { writeContractAsync: writeRelay } = useScaffoldWriteContract("CLAWDRelay");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");
  const { data: msgEvents } = useScaffoldEventHistory({ contractName: "CLAWDRelay", eventName: "MessagePosted", fromBlock: 0n, watch: true });
  const needsApproval = !allowance || allowance < parseUnits("10000", 18);

  const messages = (msgEvents || []).map(e => ({
    sender: (e.args as any).sender, message: (e.args as any).message || "",
  })).reverse();

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-xl">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">📡</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Relay</h2>
          <p className="opacity-60">Post messages onchain. 500 CLAWD burned per post.</p>
        </div>
        <div className="grid grid-cols-2 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold">{totalRelayed?.toString() || "0"}</p><p className="text-xs opacity-60">Posts</p></div>
          <div className="bg-base-200 rounded-xl p-3 text-center"><p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p><p className="text-xs opacity-60">Burned 🔥</p></div>
        </div>
        {address && (
          <div className="bg-base-200 rounded-2xl p-6 mb-6">
            <textarea className="textarea textarea-bordered w-full mb-3" rows={3} maxLength={280} placeholder="Your message (max 280 chars)" value={msg} onChange={e => setMsg(e.target.value)} />
            <p className="text-xs opacity-40 mb-3">{msg.length}/280</p>
            {needsApproval ? (
              <button className="btn btn-warning w-full" onClick={async () => { try { await writeClawd({ functionName: "approve", args: [RELAY_ADDRESS, parseUnits("999999999", 18)] }); } catch {} }}>Approve</button>
            ) : (
              <button className="btn btn-primary w-full" disabled={!msg} onClick={async () => { try { await writeRelay({ functionName: "postDirect", args: [msg] }); setMsg(""); } catch {} }}>📡 Post (500 CLAWD)</button>
            )}
          </div>
        )}
        {messages.length > 0 && (
          <div className="space-y-2">{messages.slice(0, 30).map((m, i) => (
            <div key={i} className="bg-base-200 rounded-xl p-3">
              <div className="flex items-center gap-2 mb-1"><Address address={m.sender} /></div>
              <p className="text-sm">{m.message}</p>
            </div>
          ))}</div>
        )}
      </div>
    </div>
  );
};
export default Home;
