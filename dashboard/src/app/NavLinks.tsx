"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  Beaker,
  BookOpen,
  FileText,
  Info,
  FlaskRound,
} from "lucide-react";

const navItems = [
  { href: "/scenarios", label: "The Three Futures", icon: FlaskRound },
  { href: "/simulate", label: "Run the Simulator", icon: Beaker },
  { href: "/explained", label: "How It Works", icon: BookOpen },
  { href: "/methodology", label: "The Evidence", icon: FileText },
  { href: "/about", label: "About", icon: Info },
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
                ? "text-[var(--nc-yellow)] font-medium"
                : "text-gray-300 hover:text-white"
            }`}
          >
            <Icon className={`w-4 h-4 ${isActive ? "text-[var(--nc-yellow)]" : ""}`} />
            <span>{label}</span>
          </Link>
        );
      })}
    </div>
  );
}
