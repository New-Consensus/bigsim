'use client';

import { useEffect, useRef, useState, useCallback } from 'react';
import { TransformWrapper, TransformComponent } from 'react-zoom-pan-pinch';

interface ZoomableDiagramProps {
  chart: string;
  title?: string;
}

export default function ZoomableDiagram({ chart, title }: ZoomableDiagramProps) {
  const containerRef = useRef<HTMLDivElement>(null);
  const modalContainerRef = useRef<HTMLDivElement>(null);
  const [isOpen, setIsOpen] = useState(false);
  const [svgContent, setSvgContent] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [isMobile, setIsMobile] = useState(false);

  // Detect mobile
  useEffect(() => {
    const checkMobile = () => {
      setIsMobile(window.innerWidth < 768);
    };
    checkMobile();
    window.addEventListener('resize', checkMobile);
    return () => window.removeEventListener('resize', checkMobile);
  }, []);

  // Render mermaid diagram
  useEffect(() => {
    import('mermaid').then((mermaid) => {
      mermaid.default.initialize({
        startOnLoad: false,
        theme: 'default',
        flowchart: {
          useMaxWidth: true,
          htmlLabels: true,
        },
      });

      const id = `mermaid-${Math.random().toString(36).substr(2, 9)}`;
      mermaid.default.render(id, chart.trim()).then(({ svg }) => {
        setSvgContent(svg);
        if (containerRef.current) {
          containerRef.current.innerHTML = svg;
        }
      }).catch((err) => {
        console.error('Mermaid render error:', err);
        setError(err.message);
      });
    });
  }, [chart]);

  // Update modal content when svgContent changes and modal is open
  useEffect(() => {
    if (isOpen && modalContainerRef.current && svgContent) {
      modalContainerRef.current.innerHTML = svgContent;
      // Scale SVG for better viewing in modal
      const svgEl = modalContainerRef.current.querySelector('svg');
      if (svgEl) {
        svgEl.style.maxWidth = 'none';
        svgEl.style.width = 'auto';
        svgEl.style.height = 'auto';
        svgEl.style.minWidth = '600px';
      }
    }
  }, [isOpen, svgContent]);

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
      <div className="mermaid-container flex justify-center items-center min-h-[200px]">
        <pre className="text-sm text-red-600">Diagram error: {error}</pre>
      </div>
    );
  }

  return (
    <>
      {/* Inline diagram (tappable on mobile) */}
      <div 
        ref={containerRef}
        onClick={isMobile ? openFullscreen : undefined}
        className={`mermaid-container flex justify-center items-center min-h-[200px] ${
          isMobile ? 'cursor-pointer relative' : ''
        }`}
      >
        {!svgContent && (
          <div className="animate-pulse text-slate-500">Loading diagram...</div>
        )}
        
        {/* Tap to expand hint on mobile */}
        {isMobile && svgContent && (
          <div className="absolute bottom-2 right-2 bg-black/60 text-white text-xs px-2 py-1 rounded-full flex items-center gap-1">
            <svg className="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M4 8V4m0 0h4M4 4l5 5m11-1V4m0 0h-4m4 0l-5 5M4 16v4m0 0h4m-4 0l5-5m11 5l-5-5m5 5v-4m0 4h-4" />
            </svg>
            Tap to expand
          </div>
        )}
      </div>

      {/* Fullscreen Modal */}
      {isOpen && (
        <div 
          className="fixed inset-0 z-50 flex items-center justify-center"
          role="dialog"
          aria-modal="true"
          aria-label={title || 'Diagram fullscreen view'}
        >
          {/* Dark overlay */}
          <div 
            className="absolute inset-0 bg-black/90"
            onClick={closeFullscreen}
          />
          
          {/* Close button */}
          <button
            onClick={closeFullscreen}
            className="absolute top-4 right-4 z-10 bg-white/10 hover:bg-white/20 text-white p-2 rounded-full transition-colors"
            aria-label="Close fullscreen"
          >
            <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" />
            </svg>
          </button>

          {/* Zoom controls hint */}
          <div className="absolute top-4 left-4 z-10 text-white/70 text-sm flex items-center gap-2">
            <span className="bg-white/10 px-2 py-1 rounded">Pinch to zoom</span>
            <span className="bg-white/10 px-2 py-1 rounded">Drag to pan</span>
          </div>

          {/* Reset button */}
          <div className="absolute bottom-4 left-1/2 -translate-x-1/2 z-10">
            <button
              id="reset-zoom-btn"
              className="bg-white/10 hover:bg-white/20 text-white px-4 py-2 rounded-full text-sm transition-colors"
            >
              Reset View
            </button>
          </div>

          {/* Zoomable diagram */}
          <div className="relative w-full h-full flex items-center justify-center p-8">
            <TransformWrapper
              initialScale={1}
              minScale={0.5}
              maxScale={5}
              centerOnInit={true}
              wheel={{ step: 0.1 }}
              pinch={{ step: 5 }}
              doubleClick={{ mode: 'reset' }}
            >
              {({ resetTransform }) => {
                // Connect reset button
                useEffect(() => {
                  const btn = document.getElementById('reset-zoom-btn');
                  if (btn) {
                    const handler = () => resetTransform();
                    btn.addEventListener('click', handler);
                    return () => btn.removeEventListener('click', handler);
                  }
                }, [resetTransform]);

                return (
                  <TransformComponent
                    wrapperStyle={{
                      width: '100%',
                      height: '100%',
                    }}
                    contentStyle={{
                      display: 'flex',
                      justifyContent: 'center',
                      alignItems: 'center',
                    }}
                  >
                    <div 
                      ref={modalContainerRef}
                      className="bg-white rounded-lg p-6 shadow-2xl"
                      style={{ minWidth: '300px' }}
                    />
                  </TransformComponent>
                );
              }}
            </TransformWrapper>
          </div>
        </div>
      )}
    </>
  );
}
