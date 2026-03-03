"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  Database,
  FileText,
  Network,
  SlidersHorizontal,
} from "lucide-react";

const navItems = [
  { href: "/methodology", label: "Methodology", icon: FileText },
  { href: "/data-model", label: "Data Model", icon: Network },
  { href: "/parameters", label: "Parameters", icon: SlidersHorizontal },
  { href: "/registry", label: "Registry", icon: Database },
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
