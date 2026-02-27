"use client";

import { useRef, useEffect } from "react";
import { Search, X } from "lucide-react";

interface ParamSearchProps {
  query: string;
  onChange: (query: string) => void;
  resultCount: number;
  totalCount: number;
}

export function ParamSearch({ query, onChange, resultCount, totalCount }: ParamSearchProps) {
  const inputRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    function handleKeyDown(e: KeyboardEvent) {
      if (e.key === "/" && !e.ctrlKey && !e.metaKey) {
        const target = e.target as HTMLElement;
        if (target.tagName === "INPUT" || target.tagName === "TEXTAREA") return;
        e.preventDefault();
        inputRef.current?.focus();
      }
    }
    document.addEventListener("keydown", handleKeyDown);
    return () => document.removeEventListener("keydown", handleKeyDown);
  }, []);

  return (
    <div className="relative w-full max-w-2xl mx-auto">
      <div className="relative">
        <Search className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-[var(--nc-dark-50)]" />
        <input
          ref={inputRef}
          type="text"
          value={query}
          onChange={(e) => onChange(e.target.value)}
          placeholder="Search parameters... (press / to focus)"
          className="w-full pl-12 pr-12 py-3.5 rounded-xl border-2 border-[var(--color-border)] bg-white text-[var(--color-ink)] placeholder:text-[var(--nc-dark-50)] focus:outline-none focus:border-[var(--nc-blue)] focus:ring-2 focus:ring-[var(--nc-blue)]/20 transition text-base"
        />
        {query && (
          <button
            onClick={() => onChange("")}
            className="absolute right-4 top-1/2 -translate-y-1/2 p-1 rounded-full hover:bg-gray-100 transition"
          >
            <X className="w-4 h-4 text-[var(--nc-dark-50)]" />
          </button>
        )}
      </div>
      {query && (
        <p className="mt-2 text-sm text-[var(--nc-dark-50)] text-center">
          {resultCount} of {totalCount} parameters
        </p>
      )}
    </div>
  );
}
