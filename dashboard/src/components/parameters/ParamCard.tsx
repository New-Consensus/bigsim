"use client";

import { ChevronDown, ChevronUp } from "lucide-react";
import type { ParameterEntry } from "@/lib/parameterData";
import { DomainBadge } from "./DomainBadge";
import { ClassBadge } from "./ClassBadge";
import { AuditBadge } from "./AuditBadge";

interface ParamCardProps {
  param: ParameterEntry;
  isExpanded: boolean;
  onToggle: () => void;
}

function formatDefault(param: ParameterEntry): string {
  const val = param.value ?? param.value1986 ?? param.default;
  if (val === "" || val === null || val === undefined) return "";
  const num = Number(val);
  if (isNaN(num)) return String(val);

  if (param.units === "usd_per_month") return `$${num.toLocaleString()}/mo`;
  if (param.units === "usd") return `$${num.toLocaleString()}`;
  if (param.units === "fraction" || param.units === "rate") return `${(num * 100).toFixed(1)}%`;
  if (param.units === "percent") return `${num}%`;
  if (param.units === "months" || param.units === "month") return `${num} mo`;
  if (param.units === "years" || param.units === "year") return `${num} yr`;
  if (param.units === "dimensionless" || param.units === "ratio") return `${num}`;
  if (param.units === "count") return num.toLocaleString();
  return `${num}`;
}

export function ParamCard({ param, isExpanded, onToggle }: ParamCardProps) {
  const displayValue = formatDefault(param);

  return (
    <div
      className={`card cursor-pointer ${isExpanded ? "border-[var(--nc-blue)]! shadow-[var(--shadow-glow-blue)]" : ""}`}
      onClick={onToggle}
    >
      <div className="flex items-start justify-between gap-3">
        <div className="flex-1 min-w-0">
          <div className="flex items-center gap-2 flex-wrap mb-1">
            <h3 className="font-mono font-bold text-base text-[var(--color-ink)]">
              {param.name}
            </h3>
            {displayValue && (
              <span className="text-sm font-mono text-[var(--nc-dark-50)]">
                = {displayValue}
              </span>
            )}
          </div>
          <div className="flex items-center gap-2 flex-wrap mb-2">
            <span className="text-xs text-[var(--nc-dark-50)] font-medium">
              {param.struct}
            </span>
            <span className="text-[var(--nc-dark-50)]">&middot;</span>
            <ClassBadge paramClass={param.class} />
            <DomainBadge domain={param.domain} color={param.domainColor} />
          </div>
          <p className="text-sm text-[var(--color-ink-light)] line-clamp-2">
            {param.description}
          </p>
        </div>
        <div className="flex flex-col items-end gap-2 flex-shrink-0">
          <AuditBadge verdict={param.verdict} lastAudited={param.lastAudited} />
          {isExpanded ? (
            <ChevronUp className="w-4 h-4 text-[var(--nc-dark-50)]" />
          ) : (
            <ChevronDown className="w-4 h-4 text-[var(--nc-dark-50)]" />
          )}
        </div>
      </div>
    </div>
  );
}
