'use client';

import { useEffect, useRef, useState, useCallback } from 'react';
import { TransformWrapper, TransformComponent, useControls } from 'react-zoom-pan-pinch';

interface ZoomableDiagramProps {
  chart: string;
  title?: string;
}

// Separate component for the controls to properly use hooks
function ZoomControls() {
  const { zoomIn, zoomOut, resetTransform } = useControls();
  return (
    <div className="absolute bottom-4 left-1/2 -translate-x-1/2 z-10 flex items-center gap-2">
      <button
        onClick={() => zoomOut()}
        className="bg-white/10 hover:bg-white/20 text-white w-10 h-10 rounded-full text-lg font-bold transition-colors"
      >
        −
      </button>
      <button
        onClick={() => resetTransform()}
        className="bg-white/10 hover:bg-white/20 text-white px-4 py-2 rounded-full text-sm transition-colors"
      >
        Reset
      </button>
      <button
        onClick={() => zoomIn()}
        className="bg-white/10 hover:bg-white/20 text-white w-10 h-10 rounded-full text-lg font-bold transition-colors"
      >
        +
      </button>
    </div>
  );
}

export default function ZoomableDiagram({ chart, title }: ZoomableDiagramProps) {
  const [isOpen, setIsOpen] = useState(false);
  const [svgContent, setSvgContent] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const uniqueId = useRef(`mermaid-${Math.random().toString(36).substr(2, 9)}`);

  // Render mermaid diagram
  useEffect(() => {
    let cancelled = false;
    
    import('mermaid').then((mermaid) => {
      if (cancelled) return;
      
      mermaid.default.initialize({
        startOnLoad: false,
        theme: 'default',
        flowchart: {
          useMaxWidth: true,
          htmlLabels: true,
        },
      });

      mermaid.default.render(uniqueId.current, chart.trim()).then(({ svg }) => {
        if (!cancelled) {
          setSvgContent(svg);
        }
      }).catch((err) => {
        console.error('Mermaid render error:', err);
        if (!cancelled) {
          setError(err.message);
        }
      });
    });

    return () => {
      cancelled = true;
    };
  }, [chart]);

  // Handle escape key
  useEffect(() => {
    const handleEscape = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && isOpen) {
        setIsOpen(false);
      }
    };
    document.addEventListener('keydown', handleEscape);
    return () => document.removeEventListener('keydown', handleEscape);
  }, [isOpen]);

  // Lock body scroll when modal is open
  useEffect(() => {
    if (isOpen) {
      document.body.style.overflow = 'hidden';
    } else {
      document.body.style.overflow = '';
    }
    return () => {
      document.body.style.overflow = '';
    };
  }, [isOpen]);

  const openFullscreen = useCallback(() => {
    setIsOpen(true);
  }, []);

  const closeFullscreen = useCallback(() => {
    setIsOpen(false);
  }, []);

  if (error) {
    return (
      <div className="flex justify-center items-center min-h-[200px]">
        <pre className="text-sm text-red-600">Diagram error: {error}</pre>
      </div>
    );
  }

  // Create scaled SVG for modal
  const getModalSvg = () => {
    if (!svgContent) return null;
    const parser = new DOMParser();
    const doc = parser.parseFromString(svgContent, 'image/svg+xml');
    const svg = doc.querySelector('svg');
    if (svg) {
      svg.style.maxWidth = 'none';
      svg.style.width = 'auto';
      svg.style.height = 'auto';
      svg.style.minWidth = '800px';
      return svg.outerHTML;
    }
    return svgContent;
  };

  return (
    <>
      {/* Inline diagram preview - static, with expand button */}
      <div className="relative group">
        <div className="overflow-hidden rounded-lg bg-white/5">
          <div 
            className="flex justify-center items-center min-h-[200px] max-h-[400px] overflow-hidden p-4"
            style={{ 
              maskImage: 'linear-gradient(to bottom, black 80%, transparent 100%)',
              WebkitMaskImage: 'linear-gradient(to bottom, black 80%, transparent 100%)'
            }}
          >
            {!svgContent ? (
              <div className="animate-pulse text-slate-500">Loading diagram...</div>
            ) : (
              <div 
                className="transform scale-75 origin-top"
                dangerouslySetInnerHTML={{ __html: svgContent }} 
              />
            )}
          </div>
        </div>
        
        {/* Expand button overlay */}
        {svgContent && (
          <button
            onClick={openFullscreen}
            className="absolute inset-0 flex items-center justify-center bg-black/0 hover:bg-black/40 transition-colors cursor-pointer group"
          >
            <span className="bg-white/90 hover:bg-white text-gray-800 font-medium text-sm px-4 py-2 rounded-full flex items-center gap-2 opacity-0 group-hover:opacity-100 transition-opacity shadow-lg">
              <svg className="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M4 8V4m0 0h4M4 4l5 5m11-1V4m0 0h-4m4 0l-5 5M4 16v4m0 0h4m-4 0l5-5m11 5l-5-5m5 5v-4m0 4h-4" />
              </svg>
              Expand & Zoom
            </span>
          </button>
        )}
        
        {/* Small hint at bottom */}
        {svgContent && (
          <div className="absolute bottom-2 right-2 text-xs text-gray-400 opacity-60">
            Click to expand
          </div>
        )}
      </div>

      {/* Fullscreen Modal with zoom/pan */}
      {isOpen && (
        <div 
          className="fixed inset-0 z-50 flex items-center justify-center"
          role="dialog"
          aria-modal="true"
          aria-label={title || 'Diagram fullscreen view'}
        >
          {/* Dark overlay */}
          <div 
            className="absolute inset-0 bg-black/95"
            onClick={closeFullscreen}
          />
          
          {/* Header with title and close */}
          <div className="absolute top-0 left-0 right-0 z-10 flex items-center justify-between p-4 bg-gradient-to-b from-black/80 to-transparent">
            <div className="text-white">
              {title && <h3 className="font-semibold">{title}</h3>}
              <p className="text-sm text-gray-400">Scroll to zoom • Drag to pan • Double-click to reset</p>
            </div>
            <button
              onClick={closeFullscreen}
              className="bg-white/10 hover:bg-white/20 text-white p-2 rounded-full transition-colors"
              aria-label="Close fullscreen"
            >
              <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" />
              </svg>
            </button>
          </div>

          {/* Zoomable diagram */}
          <div className="relative w-full h-full flex items-center justify-center">
            <TransformWrapper
              initialScale={0.8}
              minScale={0.3}
              maxScale={4}
              centerOnInit={true}
              wheel={{ step: 0.1 }}
              pinch={{ step: 5 }}
              doubleClick={{ mode: 'reset' }}
            >
              <TransformComponent
                wrapperStyle={{
                  width: '100%',
                  height: '100%',
                }}
                contentStyle={{
                  display: 'flex',
                  justifyContent: 'center',
                  alignItems: 'center',
                  padding: '80px 40px',
                }}
              >
                <div 
                  className="bg-white rounded-xl p-8 shadow-2xl"
                  style={{ minWidth: '400px' }}
                  dangerouslySetInnerHTML={{ __html: getModalSvg() || '' }}
                />
              </TransformComponent>
              
              {/* Zoom controls */}
              <ZoomControls />
            </TransformWrapper>
          </div>
        </div>
      )}
    </>
  );
}
