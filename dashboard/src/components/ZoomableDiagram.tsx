"use client";

import { useEffect, useRef, useState } from "react";

interface ZoomableDiagramProps {
  chart: string;
  title?: string;
}

export default function ZoomableDiagram({ chart, title }: ZoomableDiagramProps) {
  const [svgContent, setSvgContent] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const uniqueId = useRef(`mermaid-${Math.random().toString(36).substr(2, 9)}`);

  useEffect(() => {
    let cancelled = false;

    import("mermaid").then((mermaid) => {
      if (cancelled) return;

      mermaid.default.initialize({
        startOnLoad: false,
        theme: "default",
        flowchart: {
          useMaxWidth: true,
          htmlLabels: true,
        },
      });

      mermaid.default
        .render(uniqueId.current, chart.trim())
        .then(({ svg }) => {
          if (!cancelled) {
            setSvgContent(svg);
          }
        })
        .catch((err) => {
          console.error("Mermaid render error:", err);
          if (!cancelled) {
            setError(err.message);
          }
        });
    });

    return () => {
      cancelled = true;
    };
  }, [chart]);

  if (error) {
    return (
      <div className="flex justify-center items-center min-h-[200px]">
        <pre className="text-sm text-red-600">Diagram error: {error}</pre>
      </div>
    );
  }

  return (
    <div className="overflow-x-auto rounded-lg bg-white/5">
      <div className="flex justify-center items-center min-h-[200px] p-4">
        {!svgContent ? (
          <div className="animate-pulse text-slate-500">Loading diagram...</div>
        ) : (
          <div dangerouslySetInnerHTML={{ __html: svgContent }} />
        )}
      </div>
    </div>
  );
}
