'use client';

import Link from 'next/link';
import { 
  Rocket, 
  Target, 
  Github, 
  BookOpen, 
  Mail,
  ExternalLink,
  Heart
} from 'lucide-react';

export default function AboutPage() {
  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      {/* Hero */}
      <div className="bg-[var(--nc-dark)] text-white py-20 relative overflow-hidden">
        {/* Decorative gradient blob - behind content */}
        <div className="absolute top-0 right-0 w-96 h-96 bg-[var(--nc-blue)] opacity-5 rounded-full blur-3xl translate-x-1/2 -translate-y-1/2 pointer-events-none" />
        <div className="absolute bottom-0 left-0 w-64 h-64 bg-[var(--nc-yellow)] opacity-5 rounded-full blur-3xl -translate-x-1/2 translate-y-1/2 pointer-events-none" />
        
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 relative z-10">
          <h1 className="heading-display text-4xl md:text-5xl mb-6 text-white">About CrashLab</h1>
          <p className="text-xl text-gray-300 max-w-2xl">
            Everyone&apos;s talking about AI and jobs. Nobody was running the numbers. So we did. The results are stark: UBI can&apos;t work, doing nothing leads to collapse, and the only path to shared prosperity is shared ownership. But CrashLab is an open tool — test our conclusions yourself.
          </p>
        </div>
      </div>

      <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-16">
        <div className="space-y-20">
          
          {/* Mission */}
          <section>
            <div className="flex items-center gap-3 mb-8">
              <div className="w-12 h-12 rounded-xl flex items-center justify-center" style={{ backgroundColor: 'rgba(150, 162, 255, 0.2)' }}>
                <Target className="w-6 h-6 text-[#96a2ff]" />
              </div>
              <h2 className="text-3xl font-bold">Why CrashLab exists</h2>
            </div>
            
            <div className="prose prose-lg max-w-none">
              <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
                <strong className="text-[var(--nc-dark)]">We built CrashLab because nobody
                was doing the math.</strong>
              </p>

              <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
                Everyone has opinions about AI and the economy. Tech leaders say
                &quot;we&apos;ll figure it out.&quot; Politicians propose UBI. Economists wave their
                hands about &quot;creative destruction.&quot; But nobody was actually building
                rigorous simulations of what happens when a large share of all workers are
                permanently displaced.
              </p>

              <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
                When you run the simulation, three things become clear:
              </p>

              <ol className="text-lg leading-relaxed text-[var(--nc-dark-70)] space-y-3 list-decimal list-inside">
                <li>
                  <strong className="text-[var(--nc-dark)]">Without intervention, the economy
                  collapses.</strong> The demand spiral — layoffs causing less spending causing
                  more layoffs — is mathematically inevitable.
                </li>
                <li>
                  <strong className="text-[var(--nc-dark)]">UBI can&apos;t stop it.</strong> When
                  AI makes everything nearly free, profits collapse. You can&apos;t tax what
                  doesn&apos;t exist. And even if you could, people with no jobs have no bargaining
                  power. They&apos;ll get the bare minimum.
                </li>
                <li>
                  <strong className="text-[var(--nc-dark)]">Public ownership is the only path
                  that works.</strong> When the public owns the AI, prices dropping to zero
                  isn&apos;t a catastrophe — it&apos;s abundance. That&apos;s how you get 25-hour
                  work weeks, fully funded public services, and stable prosperity.
                </li>
              </ol>

              <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
                Those are our findings. But CrashLab isn&apos;t a black box that only outputs our
                conclusions. It&apos;s an open simulator — anyone can run their own scenarios, adjust
                the policy parameters, and see what the model produces. If you think UBI can work,
                test it. If you think business-as-usual government response is enough, run that
                scenario. We&apos;re confident in our results because we&apos;ve stress-tested them.
                We want you to do the same.
              </p>

              <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
                CrashLab is the evidence. New Consensus&apos;s{' '}
                <a href="https://newconsensus.com/mfa" target="_blank" rel="noopener noreferrer"
                   className="link-bold">Mission for America</a> is the policy framework. Together,
                they&apos;re an answer to the question everyone is asking and nobody has been
                willing to do the hard work to answer.
              </p>
            </div>
          </section>

          {/* Partner orgs */}
          <section className="bg-white rounded-2xl p-8 border-2 border-[var(--color-border)]">
            <h3 className="font-bold text-xl mb-6 text-center">Part of the New Consensus family</h3>
            <div className="grid md:grid-cols-2 gap-6">
              <a 
                href="https://newconsensus.com" 
                target="_blank" 
                rel="noopener noreferrer"
                className="flex items-center gap-4 p-4 rounded-xl hover:bg-[var(--nc-smoke)] transition group"
              >
                <div className="w-12 h-12 bg-[var(--nc-dark)] rounded-xl flex items-center justify-center">
                  <span className="text-xl font-bold text-white">NC</span>
                </div>
                <div className="flex-1">
                  <h4 className="font-bold group-hover:text-[var(--nc-blue)] transition">New Consensus</h4>
                  <p className="text-sm text-[var(--nc-dark-70)]">Building the intellectual foundation for a new economic paradigm</p>
                </div>
                <ExternalLink className="w-5 h-5 text-gray-400 group-hover:text-[var(--nc-blue)] transition" />
              </a>

              <a 
                href="https://newconsensus.com/mfa" 
                target="_blank" 
                rel="noopener noreferrer"
                className="flex items-center gap-4 p-4 rounded-xl hover:bg-[var(--nc-smoke)] transition group"
              >
                <div className="w-12 h-12 bg-gradient-to-br from-[var(--nc-blue)] to-[var(--nc-violet)] rounded-xl flex items-center justify-center">
                  <Rocket className="w-6 h-6 text-white" />
                </div>
                <div className="flex-1">
                  <h4 className="font-bold group-hover:text-[var(--nc-blue)] transition">Mission for America</h4>
                  <p className="text-sm text-[var(--nc-dark-70)]">Policy proposals for shared prosperity in the age of AI</p>
                </div>
                <ExternalLink className="w-5 h-5 text-gray-400 group-hover:text-[var(--nc-blue)] transition" />
              </a>
            </div>
          </section>

          {/* Get Involved */}
          <section>
            <div className="flex items-center gap-3 mb-8">
              <div className="w-12 h-12 rounded-xl flex items-center justify-center" style={{ backgroundColor: 'rgba(227, 255, 4, 0.3)' }}>
                <Heart className="w-6 h-6 text-[#191818]" />
              </div>
              <h2 className="text-3xl font-bold">Get involved</h2>
            </div>
            
            <p className="text-lg text-[var(--nc-dark-70)] mb-8">
              CrashLab is open source and we welcome contributions from economists, developers, 
              and anyone interested in understanding our economic future.
            </p>

            <div className="grid md:grid-cols-3 gap-6">
              <ActionCard 
                icon={<Github className="w-6 h-6" />}
                title="Explore the Code"
                description="View, fork, and contribute to the simulation engine."
                href="https://github.com/New-Consensus/crashlab-simulator"
                linkText="GitHub Repo"
                color="violet"
                external
              />
              <ActionCard 
                icon={<BookOpen className="w-6 h-6" />}
                title="Learn how it works"
                description="Dive into the methodology and understand the model."
                href="/methodology"
                linkText="Read Docs"
                color="blue"
              />
              <ActionCard 
                icon={<Mail className="w-6 h-6" />}
                title="Get in Touch"
                description="Questions, feedback, or ideas? Reach us at team@newconsensus.org"
                href="mailto:team@newconsensus.org"
                linkText="Email Us"
                color="green"
                external
              />
            </div>

            {/* Discord callout */}
            <div className="mt-8 p-6 bg-gradient-to-r from-[var(--nc-blue)] to-[var(--nc-violet)] rounded-2xl text-white">
              <div className="flex items-center gap-4">
                <div className="w-12 h-12 bg-white bg-opacity-20 rounded-xl flex items-center justify-center">
                  <span className="text-2xl">💬</span>
                </div>
                <div>
                  <h4 className="font-bold text-lg">Join Our Discord Community!</h4>
                  <p className="text-white text-opacity-80">
                    Discuss economic modeling, AI impact, and policy design with us. 
                    <a href="https://discord.gg/aNRd2cu5" target="_blank" rel="noopener noreferrer" className="underline ml-1">Join Discord →</a>
                  </p>
                </div>
              </div>
            </div>
          </section>

          {/* CTA */}
          <section className="text-center pt-8">
            <h3 className="text-2xl font-bold mb-4">Ready to explore?</h3>
            <p className="text-[var(--nc-dark-70)] mb-8 max-w-lg mx-auto">
              See the simulation in action and understand how AI may transform our economy.
            </p>
            <div className="flex flex-wrap justify-center gap-4">
              <Link href="/simulate" className="btn btn-primary">
                Launch Simulator
              </Link>
              <Link href="/explained" className="btn btn-outline">
                How It Works
              </Link>
            </div>
          </section>

        </div>
      </div>
    </div>
  );
}

function ActionCard({ 
  icon, 
  title, 
  description, 
  href, 
  linkText, 
  color,
  external 
}: { 
  icon: React.ReactNode;
  title: string; 
  description: string; 
  href: string; 
  linkText: string;
  color: 'violet' | 'blue' | 'green';
  external?: boolean;
}) {
  const colorClasses = {
    violet: 'bg-[var(--nc-violet)] text-white',
    blue: 'bg-[var(--nc-blue)] text-white',
    green: 'bg-[var(--nc-green)] text-white'
  };
  // Use solid colors with inline opacity for proper rendering
  const iconBgStyles = {
    violet: { backgroundColor: 'rgba(124, 58, 237, 0.15)' },
    blue: { backgroundColor: 'rgba(150, 162, 255, 0.15)' },
    green: { backgroundColor: 'rgba(0, 176, 97, 0.15)' }
  };
  const iconTextClasses = {
    violet: 'text-[#7c3aed]',
    blue: 'text-[#96a2ff]',
    green: 'text-[#00b061]'
  };

  const LinkComponent = external ? 'a' : Link;
  const extraProps = external ? { target: '_blank', rel: 'noopener noreferrer' } : {};
  
  return (
    <div className="card flex flex-col h-full">
      <div 
        className={`w-12 h-12 rounded-xl flex items-center justify-center mb-4 ${iconTextClasses[color]}`}
        style={iconBgStyles[color]}
      >
        {icon}
      </div>
      <h4 className="font-bold text-lg mb-2">{title}</h4>
      <p className="text-[var(--nc-dark-70)] text-sm mb-4 flex-grow">{description}</p>
      <LinkComponent 
        href={href} 
        className="btn btn-secondary text-sm py-2"
        {...extraProps}
      >
        {linkText} {external && <ExternalLink className="w-4 h-4 inline ml-1" />}
      </LinkComponent>
    </div>
  );
}
