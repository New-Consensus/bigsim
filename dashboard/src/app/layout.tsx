import type { Metadata } from "next";
import Link from "next/link";
import "./globals.css";
import { 
  FlaskConical, 
  Beaker, 
  BookOpen, 
  FileText, 
  Info,
  Github,
  Mail,
  ExternalLink,
  Rocket,
  FlaskRound
} from "lucide-react";
// Note: Beaker, BookOpen, FileText, Info, FlaskRound also used in Footer
import { NavLinks } from "./NavLinks";
import { MobileMenu } from "./MobileMenu";

export const metadata: Metadata = {
  title: "CrashLab — Three Futures for the AI Economy",
  description: "AI will replace most knowledge workers. What happens next depends on policy. CrashLab simulates three futures: collapse, stagnation, or shared prosperity. An open-source economic simulator from New Consensus.",
  keywords: "AI economy, economic simulation, agent-based modeling, unemployment, UBI, public ownership, three futures, New Consensus, Mission for America",
  authors: [{ name: "New Consensus" }],
  openGraph: {
    title: "CrashLab — Three Futures for the AI Economy",
    description: "AI will replace most knowledge workers. CrashLab simulates what happens next — and what we can do about it.",
    type: "website",
    url: "https://crashlab.newconsensus.com",
  },
};

function Navigation() {
  return (
    <nav className="bg-[var(--nc-dark)] text-white sticky top-0 z-50">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex items-center justify-between h-16">
          <div className="flex items-center gap-8">
            <Link href="/" className="flex items-center gap-2.5 font-bold text-xl hover:text-[var(--nc-yellow)] transition group">
              <FlaskConical className="w-7 h-7 text-[var(--nc-yellow)] group-hover:rotate-12 transition-transform" />
              <span>CrashLab</span>
            </Link>
            <NavLinks />
          </div>
          <div className="hidden md:flex items-center gap-4">
            <a 
              href="https://newconsensus.com" 
              target="_blank"
              rel="noopener noreferrer"
              className="text-gray-400 hover:text-white text-sm transition"
            >
              New Consensus
            </a>
            <a 
              href="https://github.com/New-Consensus/crashlab-simulator" 
              target="_blank"
              rel="noopener noreferrer"
              className="btn-primary px-4 py-2 rounded-lg text-sm flex items-center gap-2"
            >
              <Github className="w-4 h-4" />
              <span>GitHub</span>
            </a>
          </div>
          {/* Mobile menu */}
          <MobileMenu />
        </div>
      </div>
    </nav>
  );
}

function Footer() {
  return (
    <footer className="bg-[var(--nc-dark)] text-white py-16 mt-auto">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 md:grid-cols-4 gap-12">
          {/* Brand */}
          <div className="col-span-1 md:col-span-2">
            <div className="flex items-center gap-2.5 font-bold text-xl mb-4">
              <FlaskConical className="w-7 h-7 text-[var(--nc-yellow)]" />
              <span>CrashLab</span>
            </div>
            <p className="text-gray-400 text-sm max-w-md mb-6">
              CrashLab simulates what happens when AI replaces most knowledge workers.
              Three scenarios. Three very different outcomes. The policy choices we make now
              determine which future we get.
            </p>
            <p className="text-gray-500 text-sm">
              A project of <a href="https://newconsensus.com" target="_blank" rel="noopener noreferrer" className="text-[var(--nc-blue)] hover:text-white transition">New Consensus</a>
            </p>
          </div>
          
          {/* Resources */}
          <div>
            <h4 className="font-semibold mb-4 text-[var(--nc-yellow)] uppercase tracking-wider text-sm">Resources</h4>
            <ul className="space-y-3 text-sm text-gray-400">
              <li>
                <Link href="/scenarios" className="hover:text-white transition flex items-center gap-2">
                  <FlaskRound className="w-4 h-4" />
                  Three Futures
                </Link>
              </li>
              <li>
                <Link href="/simulate" className="hover:text-white transition flex items-center gap-2">
                  <Beaker className="w-4 h-4" />
                  Simulator
                </Link>
              </li>
              <li>
                <Link href="/explained" className="hover:text-white transition flex items-center gap-2">
                  <BookOpen className="w-4 h-4" />
                  How It Works
                </Link>
              </li>
              <li>
                <Link href="/methodology" className="hover:text-white transition flex items-center gap-2">
                  <FileText className="w-4 h-4" />
                  Methodology
                </Link>
              </li>
              <li>
                <Link href="/about" className="hover:text-white transition flex items-center gap-2">
                  <Info className="w-4 h-4" />
                  About
                </Link>
              </li>
            </ul>
          </div>
          
          {/* Connect */}
          <div>
            <h4 className="font-semibold mb-4 text-[var(--nc-yellow)] uppercase tracking-wider text-sm">Connect</h4>
            <ul className="space-y-3 text-sm text-gray-400">
              <li>
                <a href="https://newconsensus.com" target="_blank" rel="noopener noreferrer" className="hover:text-white transition flex items-center gap-2">
                  <ExternalLink className="w-4 h-4" />
                  New Consensus
                </a>
              </li>
              <li>
                <a href="https://newconsensus.com/mfa" target="_blank" rel="noopener noreferrer" className="hover:text-white transition flex items-center gap-2">
                  <Rocket className="w-4 h-4" />
                  Mission for America
                </a>
              </li>
              <li>
                <a href="https://github.com/New-Consensus/crashlab-simulator" target="_blank" rel="noopener noreferrer" className="hover:text-white transition flex items-center gap-2">
                  <Github className="w-4 h-4" />
                  GitHub Repository
                </a>
              </li>
              <li>
                <a href="mailto:team@newconsensus.org" className="hover:text-white transition flex items-center gap-2">
                  <Mail className="w-4 h-4" />
                  team@newconsensus.org
                </a>
              </li>
            </ul>
            <div className="mt-4 p-3 bg-[var(--nc-dark-80)] rounded-lg">
              <a href="https://discord.gg/aNRd2cu5" target="_blank" rel="noopener noreferrer" className="text-xs text-gray-400 hover:text-white transition flex items-center gap-2">
                💬 <span className="text-[var(--nc-blue)]">Join our Discord community →</span>
              </a>
            </div>
          </div>
        </div>
        
        {/* Bottom bar */}
        <div className="border-t border-gray-800 mt-12 pt-8 flex flex-col md:flex-row justify-between items-center gap-4 text-gray-500 text-sm">
          <p>© {new Date().getFullYear()} New Consensus. Open source under MIT License.</p>
          <div className="flex items-center gap-6">
            <a href="https://newconsensus.com" target="_blank" rel="noopener noreferrer" className="hover:text-white transition">
              newconsensus.com
            </a>
            <a href="https://github.com/New-Consensus/crashlab-simulator" target="_blank" rel="noopener noreferrer" className="hover:text-white transition flex items-center gap-1">
              <Github className="w-4 h-4" />
              Source
            </a>
          </div>
        </div>
      </div>
    </footer>
  );
}

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body className="antialiased min-h-screen flex flex-col">
        <Navigation />
        <main className="flex-grow">
          {children}
        </main>
        <Footer />
      </body>
    </html>
  );
}
