'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { 
  Beaker, 
  BookOpen, 
  FileText, 
  Info,
  FlaskRound,
  Network,
  ListChecks
} from "lucide-react";

const navItems = [
  { href: '/simulate', label: 'Simulator', icon: Beaker },
  { href: '/scenarios', label: 'Scenarios', icon: FlaskRound },
  { href: '/explained', label: 'How It Works', icon: BookOpen },
  { href: '/diagram', label: 'Diagram', icon: Network },
  { href: '/specification', label: 'Spec', icon: ListChecks },
  { href: '/methodology', label: 'Methodology', icon: FileText },
  { href: '/about', label: 'About', icon: Info },
];

export function NavLinks() {
  const pathname = usePathname();

  return (
    <div className="hidden md:flex items-center gap-6">
      {navItems.map(({ href, label, icon: Icon }) => {
        const isActive = pathname === href;
        return (
          <Link 
            key={href}
            href={href} 
            className={`flex items-center gap-1.5 transition ${
              isActive 
                ? 'text-[var(--nc-yellow)] font-medium' 
                : 'text-gray-300 hover:text-white'
            }`}
          >
            <Icon className={`w-4 h-4 ${isActive ? 'text-[var(--nc-yellow)]' : ''}`} />
            <span>{label}</span>
          </Link>
        );
      })}
    </div>
  );
}
