"use client";

import { useState, useEffect, useMemo } from "react";
import Link from "next/link";
import { 
  Database, 
  Users, 
  Building2, 
  Banknote, 
  Factory, 
  Landmark, 
  TrendingUp, 
  Home, 
  Wallet,
  Globe,
  University,
  User,
  ArrowRight,
  Search,
  CheckCircle2,
  Circle,
  AlertTriangle,
  Info
} from "lucide-react";

interface DataModelData {
  principles: string[];
  designQuestions: { number: number; question: string; status: string; recommendation: string | null }[];
  priorities: { priority: string; entity: string }[];
  entities: {
    name: string;
    priority: string;
    agentCount: number;
    propertyCount: number;
    memoryEstimateMB: number;
    properties: { field: string; type: string; stateConfig: string; default: string; notes: string; isNew: boolean }[];
  }[];
  flows: { name: string; source: string; destination: string; trigger: string; amount: string; frequency: string; category: string; isNew: boolean }[];
  occupations: { code: number; name: string; employmentThousands: number; employmentShare: number; meanAnnualWage: number; aiExposure: number; collarType: string }[];
  industries: { code: number; name: string; employmentThousands: number; firmCountThousands: number; avgAnnualWage: number; gdpShare: number }[];
  industryOccupationMix: { industryCode: number; industryName: string; occupationMix: Record<string, number> }[];
  parameters: { totalParams: number; byDomain: Record<string, number>; byVerdict: { green: number; yellow: number; red: number }; redFlagged: { name: string; struct: string; issue: string }[]; structCount: number };
}

const priorityColors: Record<string, string> = {
  P0: "bg-red-500/20 text-red-400 border-red-500/30",
  P1: "bg-yellow-500/20 text-yellow-400 border-yellow-500/30",
  P2: "bg-blue-500/20 text-blue-400 border-blue-500/30",
  P3: "bg-gray-500/20 text-gray-400 border-gray-500/30",
};

const entityIcons: Record<string, React.ReactNode> = {
  Individual: <User className="w-5 h-5" />,
  Household: <Users className="w-5 h-5" />,
  Firm: <Factory className="w-5 h-5" />,
  CommercialBank: <Banknote className="w-5 h-5" />,
  FederalReserve: <Landmark className="w-5 h-5" />,
  Government: <Landmark className="w-5 h-5" />,
  StockMarket: <TrendingUp className="w-5 h-5" />,
  HousingMarket: <Home className="w-5 h-5" />,
  PensionFund: <Wallet className="w-5 h-5" />,
  LocalGovernment: <Building2 className="w-5 h-5" />,
  Landlord: <Home className="w-5 h-5" />,
  ForeignSector: <Globe className="w-5 h-5" />,
  University: <University className="w-5 h-5" />,
};

function formatNumber(n: number): string {
  if (n >= 1e9) return (n / 1e9).toFixed(1) + "B";
  if (n >= 1e6) return (n / 1e6).toFixed(1) + "M";
  if (n >= 1e3) return (n / 1e3).toFixed(1) + "K";
  return n.toString();
}

export default function DataModelPage() {
  const [data, setData] = useState<DataModelData | null>(null);
  const [activeTab, setActiveTab] = useState("entities");
  const [selectedEntity, setSelectedEntity] = useState<string | null>(null);
  const [searchQuery, setSearchQuery] = useState("");

  useEffect(() => {
    fetch("/data/datamodel.json")
      .then((r) => r.json())
      .then(setData)
      .catch(console.error);
  }, []);

  const filteredEntities = useMemo(() => {
    if (!data) return [];
    if (!searchQuery) return data.entities;
    return data.entities.filter((e) =>
      e.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
      e.properties.some((p) => p.field.toLowerCase().includes(searchQuery.toLowerCase()))
    );
  }, [data, searchQuery]);

  const filteredFlows = useMemo(() => {
    if (!data) return [];
    if (!searchQuery) return data.flows;
    return data.flows.filter(
      (f) =>
        f.name.toLowerCase().includes(searchQuery.toLowerCase()) ||
        f.source.toLowerCase().includes(searchQuery.toLowerCase()) ||
        f.destination.toLowerCase().includes(searchQuery.toLowerCase())
    );
  }, [data, searchQuery]);

  const filteredOccupations = useMemo(() => {
    if (!data) return [];
    if (!searchQuery) return data.occupations;
    return data.occupations.filter(
      (o) => o.name.toLowerCase().includes(searchQuery.toLowerCase())
    );
  }, [data, searchQuery]);

  const filteredIndustries = useMemo(() => {
    if (!data) return [];
    if (!searchQuery) return data.industries;
    return data.industries.filter((i) =>
      i.name.toLowerCase().includes(searchQuery.toLowerCase())
    );
  }, [data, searchQuery]);

  if (!data) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-[var(--nc-cream)]">
        <div className="text-[var(--nc-dark-50)] text-lg">Loading data model...</div>
      </div>
    );
  }

  const selectedEntityData = data.entities.find((e) => e.name === selectedEntity);

  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      {/* Hero */}
      <section className="section-dark py-16 sm:py-20">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <h1 className="heading-display text-4xl sm:text-5xl text-white mb-4">
            Data Model Explorer
          </h1>
          <p className="text-gray-400 text-lg mb-8 max-w-2xl mx-auto">
            Browse the complete BigSim simulation model — entities, properties, 
            occupations, industries, flows, and design decisions.
          </p>
          
          {/* Search */}
          <div className="max-w-xl mx-auto relative">
            <Search className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-gray-400" />
            <input
              type="text"
              placeholder="Search entities, flows, occupations..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="w-full pl-12 pr-4 py-3 bg-[var(--nc-dark-80)] border border-gray-700 rounded-lg text-white placeholder-gray-500 focus:outline-none focus:border-[var(--nc-yellow)]"
            />
          </div>
        </div>
      </section>

      {/* Tabs */}
      <div className="bg-[var(--nc-dark)] border-b border-gray-800 sticky top-16 z-40">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <nav className="flex gap-1 overflow-x-auto py-2">
            {[
              { id: "entities", label: "Entities", count: data.entities.length },
              { id: "occupations", label: "Occupations & Industries", count: data.occupations.length + data.industries.length },
              { id: "parameters", label: "Parameters", count: data.parameters.totalParams },
              { id: "flows", label: "Flows", count: data.flows.length },
              { id: "decisions", label: "Design Decisions", count: data.designQuestions.length },
            ].map((tab) => (
              <button
                key={tab.id}
                onClick={() => { setActiveTab(tab.id); setSelectedEntity(null); }}
                className={`px-4 py-2 rounded-lg text-sm font-medium whitespace-nowrap transition ${
                  activeTab === tab.id
                    ? "bg-[var(--nc-yellow)] text-[var(--nc-dark)]"
                    : "text-gray-400 hover:text-white hover:bg-gray-800"
                }`}
              >
                {tab.label} ({tab.count})
              </button>
            ))}
          </nav>
        </div>
      </div>

      {/* Content */}
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
        {/* ENTITIES TAB */}
        {activeTab === "entities" && (
          <div className="space-y-6">
            {!selectedEntity ? (
              <>
                <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4">
                  {filteredEntities.map((entity) => (
                    <button
                      key={entity.name}
                      onClick={() => setSelectedEntity(entity.name)}
                      className="card text-left hover:border-[var(--nc-blue)] group"
                    >
                      <div className="flex items-start justify-between mb-3">
                        <div className={`p-2 rounded-lg ${priorityColors[entity.priority]}`}>
                          {entityIcons[entity.name] || <Database className="w-5 h-5" />}
                        </div>
                        <span className={`text-xs px-2 py-1 rounded border ${priorityColors[entity.priority]}`}>
                          {entity.priority}
                        </span>
                      </div>
                      <h3 className="font-semibold text-lg mb-1 group-hover:text-[var(--nc-blue)] transition">
                        {entity.name}
                      </h3>
                      <div className="text-sm text-gray-500 space-y-1">
                        <p>Agents: {formatNumber(entity.agentCount)}</p>
                        <p>Properties: {entity.propertyCount}</p>
                        <p>Memory: {entity.memoryEstimateMB > 0 ? `${(entity.memoryEstimateMB / 1024).toFixed(1)} GB` : "N/A"}</p>
                      </div>
                    </button>
                  ))}
                </div>
              </>
            ) : (
              <>
                <button
                  onClick={() => setSelectedEntity(null)}
                  className="text-[var(--nc-blue)] hover:text-[var(--nc-violet)] flex items-center gap-2 mb-4"
                >
                  ← Back to entities
                </button>
                {selectedEntityData && (
                  <div className="card">
                    <div className="flex items-start justify-between mb-6">
                      <div>
                        <h2 className="text-2xl font-bold mb-2">{selectedEntityData.name}</h2>
                        <div className="flex gap-4 text-sm text-gray-500">
                          <span>Priority: <span className={priorityColors[selectedEntityData.priority].split(" ")[1]}>{selectedEntityData.priority}</span></span>
                          <span>Agents: {formatNumber(selectedEntityData.agentCount)}</span>
                          <span>Properties: {selectedEntityData.propertyCount}</span>
                          <span>Memory: {selectedEntityData.memoryEstimateMB > 0 ? `${(selectedEntityData.memoryEstimateMB / 1024).toFixed(1)} GB` : "N/A"}</span>
                        </div>
                      </div>
                    </div>
                    
                    <div className="overflow-x-auto">
                      <table className="w-full text-sm">
                        <thead>
                          <tr className="border-b border-gray-200">
                            <th className="text-left py-3 px-2 font-semibold">Field</th>
                            <th className="text-left py-3 px-2 font-semibold">Type</th>
                            <th className="text-left py-3 px-2 font-semibold">State/Config</th>
                            <th className="text-left py-3 px-2 font-semibold">Default</th>
                            <th className="text-left py-3 px-2 font-semibold">Notes</th>
                          </tr>
                        </thead>
                        <tbody>
                          {selectedEntityData.properties.map((prop, i) => (
                            <tr key={i} className="border-b border-gray-100 hover:bg-gray-50">
                              <td className="py-2 px-2 font-mono text-sm">
                                {prop.field}
                                {prop.isNew && (
                                  <span className="ml-2 text-xs px-1.5 py-0.5 rounded bg-green-100 text-green-700">NEW</span>
                                )}
                              </td>
                              <td className="py-2 px-2 font-mono text-sm text-[var(--nc-blue)]">{prop.type}</td>
                              <td className="py-2 px-2">
                                <span className={`text-xs px-2 py-1 rounded ${
                                  prop.stateConfig === "state" ? "bg-purple-100 text-purple-700" :
                                  prop.stateConfig === "config" ? "bg-orange-100 text-orange-700" :
                                  "bg-gray-100 text-gray-700"
                                }`}>
                                  {prop.stateConfig}
                                </span>
                              </td>
                              <td className="py-2 px-2 font-mono text-xs text-gray-500">{prop.default}</td>
                              <td className="py-2 px-2 text-gray-600">{prop.notes}</td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  </div>
                )}
              </>
            )}
          </div>
        )}

        {/* OCCUPATIONS & INDUSTRIES TAB */}
        {activeTab === "occupations" && (
          <div className="space-y-8">
            <div>
              <h2 className="text-2xl font-bold mb-4">SOC Occupations ({data.occupations.length})</h2>
              <div className="overflow-x-auto">
                <table className="w-full text-sm">
                  <thead>
                    <tr className="border-b border-gray-200">
                      <th className="text-left py-3 px-3 font-semibold">Code</th>
                      <th className="text-left py-3 px-3 font-semibold">Occupation</th>
                      <th className="text-right py-3 px-3 font-semibold">Employment (K)</th>
                      <th className="text-right py-3 px-3 font-semibold">Share</th>
                      <th className="text-right py-3 px-3 font-semibold">Mean Wage</th>
                      <th className="text-right py-3 px-3 font-semibold">AI Exposure</th>
                      <th className="text-left py-3 px-3 font-semibold">Collar</th>
                    </tr>
                  </thead>
                  <tbody>
                    {filteredOccupations.map((occ) => (
                      <tr key={occ.code} className="border-b border-gray-100 hover:bg-gray-50">
                        <td className="py-2 px-3 font-mono">{occ.code}</td>
                        <td className="py-2 px-3 font-medium">{occ.name}</td>
                        <td className="py-2 px-3 text-right">{formatNumber(occ.employmentThousands)}</td>
                        <td className="py-2 px-3 text-right">{(occ.employmentShare * 100).toFixed(1)}%</td>
                        <td className="py-2 px-3 text-right font-mono">${occ.meanAnnualWage.toLocaleString()}</td>
                        <td className="py-2 px-3 text-right">
                          <div className="flex items-center justify-end gap-2">
                            <div className="w-16 h-2 bg-gray-200 rounded-full overflow-hidden">
                              <div 
                                className="h-full bg-red-500" 
                                style={{ width: `${occ.aiExposure * 100}%` }}
                              />
                            </div>
                            <span className="text-xs">{(occ.aiExposure).toFixed(2)}</span>
                          </div>
                        </td>
                        <td className="py-2 px-3">
                          <span className={`text-xs px-2 py-1 rounded ${
                            occ.collarType === "white" ? "bg-blue-100 text-blue-700" :
                            occ.collarType === "blue" ? "bg-amber-100 text-amber-700" :
                            "bg-gray-100 text-gray-700"
                          }`}>
                            {occ.collarType}
                          </span>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>

            <div>
              <h2 className="text-2xl font-bold mb-4">NAICS Industries ({data.industries.length})</h2>
              <div className="overflow-x-auto">
                <table className="w-full text-sm">
                  <thead>
                    <tr className="border-b border-gray-200">
                      <th className="text-left py-3 px-3 font-semibold">Code</th>
                      <th className="text-left py-3 px-3 font-semibold">Industry</th>
                      <th className="text-right py-3 px-3 font-semibold">Employment (K)</th>
                      <th className="text-right py-3 px-3 font-semibold">Firms (K)</th>
                      <th className="text-right py-3 px-3 font-semibold">Avg Wage</th>
                      <th className="text-right py-3 px-3 font-semibold">GDP Share</th>
                    </tr>
                  </thead>
                  <tbody>
                    {filteredIndustries.map((ind) => (
                      <tr key={ind.code} className="border-b border-gray-100 hover:bg-gray-50">
                        <td className="py-2 px-3 font-mono">{ind.code}</td>
                        <td className="py-2 px-3 font-medium">{ind.name}</td>
                        <td className="py-2 px-3 text-right">{formatNumber(ind.employmentThousands)}</td>
                        <td className="py-2 px-3 text-right">{formatNumber(ind.firmCountThousands)}</td>
                        <td className="py-2 px-3 text-right font-mono">${ind.avgAnnualWage.toLocaleString()}</td>
                        <td className="py-2 px-3 text-right">{(ind.gdpShare * 100).toFixed(1)}%</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          </div>
        )}

        {/* PARAMETERS TAB */}
        {activeTab === "parameters" && (
          <div className="space-y-6">
            <div className="card">
              <h2 className="text-2xl font-bold mb-4">Parameters Summary</h2>
              <p className="text-gray-600 mb-6">
                BigSim has {data.parameters.totalParams} parameters across {data.parameters.structCount} parameter structs.
                View the full explorer at{" "}
                <Link href="/parameters" className="text-[var(--nc-blue)] hover:underline">
                  /parameters
                </Link>
              </p>
              
              <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-8">
                <div className="bg-green-50 p-4 rounded-lg border border-green-200">
                  <div className="text-3xl font-bold text-green-600">{data.parameters.byVerdict.green}</div>
                  <div className="text-sm text-green-700">🟢 Verified</div>
                </div>
                <div className="bg-yellow-50 p-4 rounded-lg border border-yellow-200">
                  <div className="text-3xl font-bold text-yellow-600">{data.parameters.byVerdict.yellow}</div>
                  <div className="text-sm text-yellow-700">🟡 Needs Review</div>
                </div>
                <div className="bg-red-50 p-4 rounded-lg border border-red-200">
                  <div className="text-3xl font-bold text-red-600">{data.parameters.byVerdict.red}</div>
                  <div className="text-sm text-red-700">🔴 Red Flags</div>
                </div>
                <div className="bg-gray-50 p-4 rounded-lg border border-gray-200">
                  <div className="text-3xl font-bold text-gray-600">{data.parameters.totalParams}</div>
                  <div className="text-sm text-gray-700">Total</div>
                </div>
              </div>

              <div>
                <h3 className="font-semibold mb-3">Parameters by Domain</h3>
                <div className="flex flex-wrap gap-2">
                  {Object.entries(data.parameters.byDomain).map(([domain, count]) => (
                    <span key={domain} className="px-3 py-1 bg-gray-100 rounded-full text-sm">
                      {domain}: {count}
                    </span>
                  ))}
                </div>
              </div>
            </div>

            <div className="card">
              <h3 className="font-semibold mb-4 flex items-center gap-2">
                <AlertTriangle className="w-5 h-5 text-red-500" />
                Red-Flagged Parameters
              </h3>
              <div className="space-y-3">
                {data.parameters.redFlagged.map((param, i) => (
                  <div key={i} className="flex items-start gap-3 p-3 bg-red-50 rounded-lg border border-red-100">
                    <AlertTriangle className="w-4 h-4 text-red-500 mt-0.5 flex-shrink-0" />
                    <div>
                      <code className="text-sm font-mono text-red-700">{param.name}</code>
                      <span className="text-xs text-gray-500 ml-2">({param.struct})</span>
                      <p className="text-sm text-gray-600 mt-1">{param.issue}</p>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          </div>
        )}

        {/* FLOWS TAB */}
        {activeTab === "flows" && (
          <div className="space-y-6">
            {["Labor & Income", "Consumption & Investment", "Housing", "Government Transfers", "Banking", "Pension", "Education"].map((category) => {
              const categoryFlows = filteredFlows.filter((f) => f.category === category);
              if (categoryFlows.length === 0) return null;
              return (
                <div key={category} className="card">
                  <h2 className="text-xl font-bold mb-4">{category}</h2>
                  <div className="space-y-3">
                    {categoryFlows.map((flow, i) => (
                      <div key={i} className="flex items-center gap-4 p-3 bg-gray-50 rounded-lg">
                        <div className="flex-1 font-medium">{flow.name}</div>
                        <div className="flex items-center gap-2 text-sm text-gray-500">
                          <span className="px-2 py-1 bg-blue-100 text-blue-700 rounded">{flow.source}</span>
                          <ArrowRight className="w-4 h-4" />
                          <span className="px-2 py-1 bg-green-100 text-green-700 rounded">{flow.destination}</span>
                        </div>
                        <div className="text-xs text-gray-400 w-24 text-right">{flow.frequency}</div>
                        {flow.isNew && (
                          <span className="text-xs px-2 py-1 bg-green-100 text-green-700 rounded">NEW</span>
                        )}
                      </div>
                    ))}
                  </div>
                </div>
              );
            })}
          </div>
        )}

        {/* DESIGN DECISIONS TAB */}
        {activeTab === "decisions" && (
          <div className="space-y-6">
            <div className="card">
              <h2 className="text-2xl font-bold mb-4">DECIDED Principles</h2>
              <div className="space-y-4">
                {data.principles.map((principle, i) => (
                  <div key={i} className="flex items-start gap-3 p-4 bg-green-50 rounded-lg border border-green-100">
                    <CheckCircle2 className="w-5 h-5 text-green-600 mt-0.5 flex-shrink-0" />
                    <p className="text-gray-700">{principle}</p>
                  </div>
                ))}
              </div>
            </div>

            <div className="card">
              <h2 className="text-2xl font-bold mb-4">Design Questions</h2>
              <div className="space-y-4">
                {data.designQuestions.map((dq) => (
                  <div key={dq.number} className="p-4 bg-gray-50 rounded-lg">
                    <div className="flex items-center gap-3 mb-2">
                      <span className="font-mono text-sm text-gray-500">Q{dq.number}</span>
                      <h3 className="font-semibold">{dq.question}</h3>
                      {dq.status === "decided" ? (
                        <span className="px-2 py-1 bg-green-100 text-green-700 text-xs rounded-full flex items-center gap-1">
                          <CheckCircle2 className="w-3 h-3" /> Decided
                        </span>
                      ) : (
                        <span className="px-2 py-1 bg-yellow-100 text-yellow-700 text-xs rounded-full flex items-center gap-1">
                          <Circle className="w-3 h-3" /> Open
                        </span>
                      )}
                    </div>
                    {dq.recommendation && (
                      <p className="text-sm text-gray-600 ml-8">{dq.recommendation}</p>
                    )}
                  </div>
                ))}
              </div>
            </div>

            {data.priorities.length > 0 && (
              <div className="card">
                <h2 className="text-2xl font-bold mb-4">Entity Priorities</h2>
                <div className="overflow-x-auto">
                  <table className="w-full text-sm">
                    <thead>
                      <tr className="border-b border-gray-200">
                        <th className="text-left py-3 px-3 font-semibold">Priority</th>
                        <th className="text-left py-3 px-3 font-semibold">Entity</th>
                      </tr>
                    </thead>
                    <tbody>
                      {data.priorities.map((p, i) => (
                        <tr key={i} className="border-b border-gray-100">
                          <td className="py-2 px-3">
                            <span className={`px-2 py-1 rounded text-xs font-medium ${priorityColors[p.priority]}`}>
                              {p.priority}
                            </span>
                          </td>
                          <td className="py-2 px-3 font-medium">{p.entity}</td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </div>
            )}
          </div>
        )}
      </div>
    </div>
  );
}
