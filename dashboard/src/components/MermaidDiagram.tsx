'use client';

import { useEffect, useRef, useState } from 'react';
import mermaid from 'mermaid';

interface MermaidDiagramProps {
  chart: string;
  className?: string;
  theme?: 'dark' | 'light';
}

// Initialize mermaid once
let initialized = false;

export default function MermaidDiagram({ chart, className = '', theme = 'dark' }: MermaidDiagramProps) {
  const containerRef = useRef<HTMLDivElement>(null);
  const [svg, setSvg] = useState<string>('');
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!initialized) {
      mermaid.initialize({
        startOnLoad: false,
        theme: theme === 'dark' ? 'dark' : 'default',
        themeVariables: theme === 'dark' ? {
          primaryColor: '#96a2ff',
          primaryTextColor: '#fff',
          primaryBorderColor: '#96a2ff',
          lineColor: '#7f7a7a',
          secondaryColor: '#333131',
          tertiaryColor: '#191818',
          background: '#191818',
          mainBkg: '#333131',
          nodeBorder: '#96a2ff',
          clusterBkg: '#333131',
          titleColor: '#fff',
          edgeLabelBackground: '#191818',
        } : {},
        flowchart: {
          htmlLabels: true,
          curve: 'basis',
          padding: 15,
        },
        securityLevel: 'loose',
      });
      initialized = true;
    }

    const renderDiagram = async () => {
      if (!containerRef.current) return;
      
      try {
        const id = `mermaid-${Math.random().toString(36).substr(2, 9)}`;
        const { svg } = await mermaid.render(id, chart);
        setSvg(svg);
        setError(null);
      } catch (err) {
        console.error('Mermaid rendering error:', err);
        setError('Failed to render diagram');
      }
    };

    renderDiagram();
  }, [chart, theme]);

  if (error) {
    return (
      <div className={`bg-red-500/10 border border-red-500/30 rounded-lg p-4 text-red-300 ${className}`}>
        {error}
      </div>
    );
  }

  return (
    <div 
      ref={containerRef}
      className={`mermaid-diagram overflow-x-auto ${className}`}
      style={{ minHeight: '300px' }}
      dangerouslySetInnerHTML={{ __html: svg }}
    />
  );
}
