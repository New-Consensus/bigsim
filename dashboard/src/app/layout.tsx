import type { Metadata } from "next";
import { Geist, Geist_Mono } from "next/font/google";
import Link from "next/link";
import "./globals.css";

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
});

export const metadata: Metadata = {
  title: "CrashLab - Understanding AI's Economic Impact",
  description: "An agent-based economic simulator helping policymakers, researchers, and citizens understand how AI may transform our economy—and what we can do about it.",
  keywords: "AI economy, economic simulation, agent-based modeling, unemployment, UBI, job guarantee, New Consensus",
  authors: [{ name: "New Consensus" }],
  openGraph: {
    title: "CrashLab - Understanding AI's Economic Impact",
    description: "Simulate AI-driven economic transitions before they happen.",
    type: "website",
    url: "https://crashlab.newconsensus.com",
  },
};

function Navigation() {
  return (
    <nav className="bg-slate-900 text-white sticky top-0 z-50">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex items-center justify-between h-16">
          <div className="flex items-center gap-8">
            <Link href="/" className="flex items-center gap-2 font-bold text-xl hover:text-blue-400 transition">
              <span className="text-2xl">🧪</span>
              <span>CrashLab</span>
            </Link>
            <div className="hidden md:flex items-center gap-6">
              <Link href="/simulate" className="text-gray-300 hover:text-white transition">
                Simulator
              </Link>
              <Link href="/explained" className="text-gray-300 hover:text-white transition">
                How It Works
              </Link>
              <Link href="/methodology" className="text-gray-300 hover:text-white transition">
                Methodology
              </Link>
              <Link href="/about" className="text-gray-300 hover:text-white transition">
                About
              </Link>
            </div>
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
              href="https://github.com/exzackley/beforeit-sim" 
              target="_blank"
              rel="noopener noreferrer"
              className="bg-blue-600 hover:bg-blue-700 px-4 py-2 rounded-lg text-sm font-medium transition"
            >
              GitHub
            </a>
          </div>
          {/* Mobile menu button - simplified for now */}
          <div className="md:hidden">
            <Link href="/simulate" className="bg-blue-600 hover:bg-blue-700 px-4 py-2 rounded-lg text-sm font-medium transition">
              Simulator
            </Link>
          </div>
        </div>
      </div>
    </nav>
  );
}

function Footer() {
  return (
    <footer className="bg-slate-900 text-white py-12 mt-auto">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 md:grid-cols-4 gap-8">
          <div className="col-span-1 md:col-span-2">
            <div className="flex items-center gap-2 font-bold text-xl mb-4">
              <span className="text-2xl">🧪</span>
              <span>CrashLab</span>
            </div>
            <p className="text-gray-400 text-sm max-w-md">
              An open-source economic simulation platform helping us understand 
              AI's impact on the economy before it's too late.
            </p>
            <p className="text-gray-500 text-xs mt-4">
              A project of New Consensus
            </p>
          </div>
          <div>
            <h4 className="font-semibold mb-4">Resources</h4>
            <ul className="space-y-2 text-sm text-gray-400">
              <li><Link href="/simulate" className="hover:text-white transition">Simulator</Link></li>
              <li><Link href="/explained" className="hover:text-white transition">How It Works</Link></li>
              <li><Link href="/methodology" className="hover:text-white transition">Methodology</Link></li>
              <li><Link href="/about" className="hover:text-white transition">About</Link></li>
            </ul>
          </div>
          <div>
            <h4 className="font-semibold mb-4">Connect</h4>
            <ul className="space-y-2 text-sm text-gray-400">
              <li>
                <a href="https://newconsensus.com" target="_blank" rel="noopener noreferrer" className="hover:text-white transition">
                  New Consensus
                </a>
              </li>
              <li>
                <a href="https://missionforamerica.com" target="_blank" rel="noopener noreferrer" className="hover:text-white transition">
                  Mission for America
                </a>
              </li>
              <li>
                <a href="https://github.com/exzackley/beforeit-sim" target="_blank" rel="noopener noreferrer" className="hover:text-white transition">
                  GitHub Repository
                </a>
              </li>
            </ul>
          </div>
        </div>
        <div className="border-t border-gray-800 mt-8 pt-8 text-center text-gray-500 text-sm">
          <p>© {new Date().getFullYear()} New Consensus. Open source under MIT License.</p>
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
      <body
        className={`${geistSans.variable} ${geistMono.variable} antialiased min-h-screen flex flex-col`}
      >
        <Navigation />
        <main className="flex-grow">
          {children}
        </main>
        <Footer />
      </body>
    </html>
  );
}
