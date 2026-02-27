import { CLASS_LABELS } from "@/lib/parameterData";

const CLASS_STYLES: Record<string, { bg: string; text: string; border: string }> = {
  initial_condition: { bg: "bg-blue-50", text: "text-blue-700", border: "border-blue-200" },
  fixed_exogenous: { bg: "bg-gray-50", text: "text-gray-700", border: "border-gray-200" },
  time_varying_exogenous: { bg: "bg-amber-50", text: "text-amber-700", border: "border-amber-200" },
  simulation_knob: { bg: "bg-purple-50", text: "text-purple-700", border: "border-purple-200" },
};

interface ClassBadgeProps {
  paramClass: string;
}

export function ClassBadge({ paramClass }: ClassBadgeProps) {
  const style = CLASS_STYLES[paramClass] || CLASS_STYLES.fixed_exogenous;
  const label = CLASS_LABELS[paramClass] || paramClass;

  return (
    <span
      className={`inline-flex items-center px-2 py-0.5 rounded text-xs font-medium border ${style.bg} ${style.text} ${style.border}`}
    >
      {label}
    </span>
  );
}
