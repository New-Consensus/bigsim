'use client';

import { useState } from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { 
  Menu,
  X,
  Beaker, 
  BookOpen, 
  FileText, 
  Info,
  FlaskRound,
  Github,
  ExternalLink,
  Network,
  ListChecks
} from "lucide-react";

const navItems = [
  { href: '/simulate', label: 'Simulator', icon: Beaker },
  { href: '/scenarios', label: 'Scenarios', icon: FlaskRound },
  { href: '/explained', label: 'How It Works', icon: BookOpen },
  { href: '/diagram', label: 'Diagram', icon: Network },
  { href: '/specification', label: 'Specification', icon: ListChecks },
  { href: '/methodology', label: 'Methodology', icon: FileText },
  { href: '/about', label: 'About', icon: Info },
];

export function MobileMenu() {
  const [isOpen, setIsOpen] = useState(false);
  const pathname = usePathname();

  return (
    <div className="md:hidden">
      {/* Hamburger Button */}
      <button
        onClick={() => setIsOpen(!isOpen)}
        className="p-2 text-gray-300 hover:text-white transition"
        aria-label="Toggle menu"
      >
        {isOpen ? <X className="w-6 h-6" /> : <Menu className="w-6 h-6" />}
      </button>

      {/* Mobile Menu Overlay */}
      {isOpen && (
        <>
          {/* Backdrop */}
          <div 
            className="fixed inset-0 bg-black/50 z-40"
            onClick={() => setIsOpen(false)}
          />
          
          {/* Menu Panel */}
          <div className="fixed top-16 left-0 right-0 bg-[var(--nc-dark)] border-t border-gray-800 z-50 shadow-xl">
            <div className="max-w-7xl mx-auto px-4 py-4">
              <div className="space-y-1">
                {navItems.map(({ href, label, icon: Icon }) => {
                  const isActive = pathname === href;
                  return (
                    <Link
                      key={href}
                      href={href}
                      onClick={() => setIsOpen(false)}
                      className={`flex items-center gap-3 px-4 py-3 rounded-lg transition ${
                        isActive 
                          ? 'bg-[var(--nc-yellow)] text-[var(--nc-dark)] font-medium' 
                          : 'text-gray-300 hover:bg-gray-800 hover:text-white'
                      }`}
                    >
                      <Icon className="w-5 h-5" />
                      <span>{label}</span>
                    </Link>
                  );
                })}
              </div>
              
              {/* External Links */}
              <div className="mt-4 pt-4 border-t border-gray-800 space-y-1">
                <a
                  href="https://newconsensus.com"
                  target="_blank"
                  rel="noopener noreferrer"
                  className="flex items-center gap-3 px-4 py-3 rounded-lg text-gray-400 hover:bg-gray-800 hover:text-white transition"
                >
                  <ExternalLink className="w-5 h-5" />
                  <span>New Consensus</span>
                </a>
                <a
                  href="https://github.com/New-Consensus/crashlab-simulator"
                  target="_blank"
                  rel="noopener noreferrer"
                  className="flex items-center gap-3 px-4 py-3 rounded-lg text-gray-400 hover:bg-gray-800 hover:text-white transition"
                >
                  <Github className="w-5 h-5" />
                  <span>GitHub</span>
                </a>
              </div>
            </div>
          </div>
        </>
      )}
    </div>
  );
}
