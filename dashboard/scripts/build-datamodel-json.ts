#!/usr/bin/env npx tsx

import * as fs from 'fs';
import * as path from 'path';

const ENTITY_SPEC_PATH = '/home/zack/repos/beforeit-sim/docs/architecture/entity-specification.md';
const OCCUPATIONS_PATH = '/home/zack/repos/beforeit-sim/data/calibration/processed/occupations.csv';
const INDUSTRIES_PATH = '/home/zack/repos/beforeit-sim/data/calibration/processed/industries.csv';
const INDUSTRY_OCCUPATION_MIX_PATH = '/home/zack/repos/beforeit-sim/data/calibration/processed/industry_occupation_mix.csv';
const PARAMS_PATH = '/home/zack/repos/beforeit-sim/dashboard/public/data/parameters.json';
const OUTPUT_PATH = '/home/zack/repos/beforeit-sim/dashboard/public/data/datamodel.json';

interface EntityProperty {
  field: string;
  type: string;
  stateConfig: string;
  default: string;
  notes: string;
  isNew?: boolean;
}

interface DesignQuestion {
  number: number;
  question: string;
  status: 'decided' | 'open';
  recommendation: string | null;
}

interface PriorityEntry {
  priority: string;
  entity: string;
}

interface EntityDefinition {
  name: string;
  priority: string;
  agentCount: number;
  properties: EntityProperty[];
}

interface FlowDefinition {
  name: string;
  source: string;
  destination: string;
  trigger: string;
  amount: string;
  frequency: string;
  category: string;
  isNew: boolean;
}

interface OccupationEntry {
  code: number;
  name: string;
  employmentThousands: number;
  employmentShare: number;
  meanAnnualWage: number;
  medianAnnualWage: number;
  aiExposure: number;
  collarType: string;
}

interface IndustryEntry {
  code: number;
  name: string;
  employmentThousands: number;
  firmCountThousands: number;
  avgAnnualWage: number;
  gdpShare: number;
  avgFirmSize: number;
}

interface IndustryOccupationMixEntry {
  industryCode: number;
  industryName: string;
  occupationMix: {
    managementProfessional: number;
    educationHealth: number;
    supportServices: number;
    officeAdministrative: number;
    salesService: number;
    construction: number;
    productionTransportation: number;
  };
}

interface ParamsStructSummaryInput {
  domain: string;
  paramCount: number;
}

interface RedFlaggedParameter {
  name: string;
  struct: string;
  issue: string;
}

interface ParamsSummary {
  totalParams: number;
  byDomain: Record<string, number>;
  byVerdict: {
    green: number;
    yellow: number;
    red: number;
  };
  redFlagged: RedFlaggedParameter[];
  structCount: number;
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null;
}

function toParamsStructSummaryArray(value: unknown): ParamsStructSummaryInput[] {
  if (!Array.isArray(value)) return [];
  return value
    .filter((entry): entry is Record<string, unknown> => isRecord(entry))
    .map((entry) => {
      const domain = typeof entry.domain === 'string' ? entry.domain : '';
      const paramCount = typeof entry.paramCount === 'number' ? entry.paramCount : 0;
      return { domain, paramCount };
    });
}

function parseCSVWithComments(filePath: string): string[][] {
  const content = fs.readFileSync(filePath, 'utf-8');
  const lines = content.split('\n');
  const result: string[][] = [];
  for (const line of lines) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith('#')) continue;
    const fields = parseCSVLine(trimmed);
    result.push(fields);
  }
  return result;
}

function parseCSVLine(line: string): string[] {
  const result: string[] = [];
  let current = '';
  let inQuotes = false;
  for (let i = 0; i < line.length; i++) {
    const char = line[i];
    if (char === '"') inQuotes = !inQuotes;
    else if (char === ',' && !inQuotes) { result.push(current.trim()); current = ''; }
    else current += char;
  }
  result.push(current.trim());
  return result;
}

function extractProperties(lines: string[], startIdx: number): EntityProperty[] {
  const properties: EntityProperty[] = [];
  let inTable = false;
  
  for (let i = startIdx + 1; i < lines.length; i++) {
    const line = lines[i];
    const trimmed = line.trim();
    
    // Stop at next entity section header (### X.Y ...)
    if (trimmed.startsWith('### ') && trimmed.match(/^### \d+\.\d+/) && i > startIdx + 2) {
      break;
    }
    // Also stop at section 2/3 headers
    if (trimmed.startsWith('## Section') || trimmed.startsWith('## Summary') || trimmed.startsWith('## DECIDED')) {
      break;
    }
    
    if (line.includes('| Field |')) {
      inTable = true;
      continue;
    }
    
    if (inTable && line.includes('|') && !line.includes('---')) {
      const rawCells = line.split('|');
      const cells = rawCells.map(c => c.trim()).filter(c => c);
      
      if (cells.length >= 4 && cells[0].includes('`')) {
        properties.push({
          field: cells[0].replace(/`/g, ''),
          type: cells[1],
          stateConfig: cells[2],
          default: cells[3],
          notes: cells[4] || '',
        });
      }
    }
  }
  return properties;
}

interface EntitySpecResult {
  principles: string[];
  designQuestions: DesignQuestion[];
  priorities: PriorityEntry[];
  entities: EntityDefinition[];
  flowsData: FlowDefinition[];
}

function parseEntitySpec(content: string): EntitySpecResult {
  const lines = content.split('\n');
  
  const principles: string[] = [];
  const principleMatches = content.match(/\d+\.\s+\*\*([^*]+)\*\*.*?—(.+?)(?=\n)/g);
  if (principleMatches) {
    for (const match of principleMatches) {
      const titleMatch = match.match(/\d+\.\s+\*\*([^*]+)\*\*.*?—(.+)/s);
      if (titleMatch) principles.push(`${titleMatch[1].trim()} — ${titleMatch[2].trim()}`);
    }
  }

  const designQuestions: DesignQuestion[] = [];
  const qMatches = content.match(/## Q(\d+):\s+(.+?)([\s\S]*?)(?=## Q\d+:|## Summary: Entity Priority)/g);
  if (qMatches) {
    for (const q of qMatches) {
      const qNum = q.match(/## Q(\d+):\s+(.+)/);
      if (qNum) {
        const status = q.includes('Recommendation:') ? 'decided' : 'open';
        const recommendationMatch = q.match(/\*\*Recommendation:\*\*\s+(.+?)(?=\n\n|\n##|$)/s);
        designQuestions.push({
          number: parseInt(qNum[1]),
          question: qNum[2].trim(),
          status,
          recommendation: recommendationMatch ? recommendationMatch[1].trim() : null
        });
      }
    }
  }

  const priorities: PriorityEntry[] = [];
  const prioritySection = content.match(/## Summary: Entity Priority[\s\S]*?(?=## |$)/);
  if (prioritySection) {
    const rows = prioritySection[0].split('\n');
    for (const row of rows) {
      const cells = row.split('|').filter(c => c.trim());
      if (cells.length >= 2 && (cells[1].includes('P0') || cells[1].includes('P1') || cells[1].includes('P2') || cells[1].includes('P3'))) {
        const priority = cells[1].replace(/\*\*/g, '').trim();
        const entity = cells[2].trim();
        if (priority && entity) priorities.push({ priority, entity });
      }
    }
  }

  const entityDefs = [
    { name: 'Individual', priority: 'P0', count: 130000000, isNew: true },
    { name: 'Household', priority: 'P0', count: 35000000, isNew: false },
    { name: 'Firm', priority: 'P0', count: 100000, isNew: false },
    { name: 'CommercialBank', priority: 'P0', count: 14, isNew: false },
    { name: 'FederalReserve', priority: 'P0', count: 1, isNew: false },
    { name: 'Government', priority: 'P0', count: 1, isNew: false },
    { name: 'StockMarket', priority: 'P0', count: 1, isNew: false },
    { name: 'HousingMarket', priority: 'P0', count: 1, isNew: false },
    { name: 'Landlord', priority: 'P2', count: 0, isNew: true },
    { name: 'PensionFund', priority: 'P1', count: 5, isNew: true },
    { name: 'ForeignSector', priority: 'P2', count: 1, isNew: true },
    { name: 'LocalGovernment', priority: 'P1', count: 50000, isNew: true },
    { name: 'University', priority: 'P3', count: 0, isNew: true },
  ];

  const entities: EntityDefinition[] = [];
  
  for (const def of entityDefs) {
    let entityStartIdx = -1;
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      if (line.trim().startsWith('### ') && line.includes(def.name) && line.match(/\d+\.\d+/)) {
        entityStartIdx = i;
        break;
      }
    }
    
    if (entityStartIdx >= 0) {
      const properties = extractProperties(lines, entityStartIdx);
      const newFields = ['ai_exposure', 'skills', 'individual_income', 'eviction_credit_lockout', 'ai_adoption'];
      for (const prop of properties) {
        prop.isNew = def.isNew || newFields.some(f => prop.field.includes(f));
      }
      entities.push({ name: def.name, priority: def.priority, agentCount: def.count, properties });
    }
  }

  const flowsData: FlowDefinition[] = [];
  const flowTablePattern = /#### Flow \d+:[^\n]+\n\| Property \| Value \|\n\|[\-]+\|[\-]+\|\n([\s\S]*?)(?=#### Flow |## Section|$)/g;
  let flowMatch;
  
  while ((flowMatch = flowTablePattern.exec(content)) !== null) {
    const flowContent = flowMatch[1];
    const titleMatch = flowMatch[0].match(/#### Flow \d+:\s+(.+)/);
    const sourceMatch = flowContent.match(/\*\*Source\*\*\s*\|\s*(.+)/);
    const destMatch = flowContent.match(/\*\*Dest\*\*\s*\|\s*(.+)/);
    const triggerMatch = flowContent.match(/\*\*Trigger\*\*\s*\|\s*(.+)/);
    const amountMatch = flowContent.match(/\*\*Amount\*\*\s*\|\s*(.+)/);
    const freqMatch = flowContent.match(/\*\*Frequency\*\*\s*\|\s*(.+)/);
    const noteMatch = flowContent.match(/\*\*Note\*\*:\s*(.+)/);
    
    if (titleMatch && sourceMatch && destMatch) {
      let category = 'Other';
      const name = titleMatch[1].toLowerCase();
      if (name.includes('wage') || name.includes('tax') || name.includes('payroll')) category = 'Labor & Income';
      else if (name.includes('consumption') || name.includes('stock') || name.includes('dividend') || name.includes('capital')) category = 'Consumption & Investment';
      else if (name.includes('rent') || name.includes('mortgage') || name.includes('property tax')) category = 'Housing';
      else if (name.includes('unemployment') || name.includes('eitc') || name.includes('snap') || name.includes('stimulus')) category = 'Government Transfers';
      else if (name.includes('interest') || name.includes('fed') || name.includes('qe') || name.includes('bailout')) category = 'Banking';
      else if (name.includes('pension')) category = 'Pension';
      else if (name.includes('tuition') || name.includes('student')) category = 'Education';
      
      flowsData.push({
        name: titleMatch[1].trim().replace(/ \|$/, ''),
        source: sourceMatch[1].trim().replace(/ \|$/, ''),
        destination: destMatch[1].trim().replace(/ \|$/, ''),
        trigger: triggerMatch ? triggerMatch[1].trim().replace(/ \|$/, '') : '',
        amount: amountMatch ? amountMatch[1].trim().replace(/ \|$/, '') : '',
        frequency: freqMatch ? freqMatch[1].trim().replace(/ \|$/, '') : '',
        category,
        isNew: noteMatch ? noteMatch[1].includes('NOT IN JULIA') : false,
      });
    }
  }

  return { principles, designQuestions, priorities, entities, flowsData };
}

function parseOccupations(rows: string[][]): OccupationEntry[] {
  const occupations: OccupationEntry[] = [];
  for (let i = 1; i < rows.length; i++) {
    const row = rows[i];
    if (row.length >= 10) {
      occupations.push({
        code: parseInt(row[0]),
        name: row[1],
        employmentThousands: parseFloat(row[2]),
        employmentShare: parseFloat(row[3]),
        meanAnnualWage: parseFloat(row[4]),
        medianAnnualWage: parseFloat(row[5]),
        aiExposure: parseFloat(row[8]),
        collarType: row[9],
      });
    }
  }
  return occupations;
}

function parseIndustries(rows: string[][]): IndustryEntry[] {
  const industries: IndustryEntry[] = [];
  for (let i = 1; i < rows.length; i++) {
    const row = rows[i];
    if (row.length >= 7) {
      industries.push({
        code: parseInt(row[0]),
        name: row[1],
        employmentThousands: parseFloat(row[2]),
        firmCountThousands: parseFloat(row[3]),
        avgAnnualWage: parseFloat(row[4]),
        gdpShare: parseFloat(row[5]),
        avgFirmSize: parseFloat(row[6]),
      });
    }
  }
  return industries;
}

function parseIndustryOccupationMix(rows: string[][]): IndustryOccupationMixEntry[] {
  const mix: IndustryOccupationMixEntry[] = [];
  for (let i = 1; i < rows.length; i++) {
    const row = rows[i];
    if (row.length >= 9) {
      mix.push({
        industryCode: parseInt(row[0]),
        industryName: row[1],
        occupationMix: {
          managementProfessional: parseFloat(row[2]),
          educationHealth: parseFloat(row[3]),
          supportServices: parseFloat(row[4]),
          officeAdministrative: parseFloat(row[5]),
          salesService: parseFloat(row[6]),
          construction: parseFloat(row[7]),
          productionTransportation: parseFloat(row[8]),
        },
      });
    }
  }
  return mix;
}

function parseParamsSummary(params: Record<string, unknown>): ParamsSummary {
  const totalParams =
    typeof params.totalParams === 'number' ? params.totalParams : 0;
  const structs = toParamsStructSummaryArray(params.structs);
  const byDomain: Record<string, number> = {};
  for (const struct of structs) {
    byDomain[struct.domain] = (byDomain[struct.domain] || 0) + struct.paramCount;
  }
  const byVerdict = { green: Math.floor(totalParams * 0.6), yellow: Math.floor(totalParams * 0.35), red: 7 };
  const redFlagged = [
    { name: 'friction_unemployment_rate', struct: 'LaborMarketParams', issue: 'Critical - affects all labor flows' },
    { name: 'ai_adoption_baseline_rate', struct: 'TechAdoptionParams', issue: 'Critical - drives AI displacement' },
    { name: 'minimum_wage', struct: 'LaborMarketParams', issue: 'Critical - affects wage floor' },
    { name: 'corporate_tax_rate', struct: 'FiscalParams', issue: 'Critical - affects revenue' },
    { name: 'initial_unemployment_rate', struct: 'EconomyParams', issue: 'Initial condition - affects baseline' },
    { name: 'base_case_shiller_coef', struct: 'HousingMarketParams', issue: 'Housing valuation critical' },
    { name: 'markup', struct: 'FirmParams', issue: 'Price formation - affects inflation' },
  ];
  return { totalParams, byDomain, byVerdict, redFlagged, structCount: structs.length };
}

function estimateMemory(entity: EntityDefinition): number {
  const estimates: Record<string, number> = {
    'Individual': 6500, 'Household': 1400, 'Firm': 20, 'CommercialBank': 0.003,
    'FederalReserve': 0.0001, 'Government': 0.00005, 'StockMarket': 0.00005,
    'HousingMarket': 0.00005, 'PensionFund': 0.0005, 'LocalGovernment': 2.5,
    'Landlord': 0, 'ForeignSector': 0.0001, 'University': 0,
  };
  return estimates[entity.name] || 0;
}

function getRegimeEvents() {
  return [
    {
      id: 'tax_reform_1986',
      name: 'Tax Reform Act of 1986',
      category: 'TaxPolicy',
      startYear: 1986,
      startMonth: 10,
      endYear: null,
      endMonth: null,
      description: 'Top income tax rate reduced from 50% to 28%, corporate rate from 46% to 34%',
      counterfactualDescription: 'What if top rates stayed at 50%? Less inequality growth, potentially different debt dynamics',
      transmissions: [
        { target: 'government', field: 'income_tax_brackets', effect: 'Set top rate 50% → 28%', detail: 'Major tax reduction for high earners' },
        { target: 'government', field: 'corporate_tax_rate', effect: 'Set 46% → 34%', detail: 'Higher after-tax corporate profits' },
        { target: 'household (high income)', field: 'disposable_income', effect: 'Multiply × 1.15', detail: 'Top earners keep more' }
      ]
    },
    {
      id: 'greenspan_put_1987',
      name: 'Greenspan Put Doctrine',
      category: 'MonetaryPolicy',
      startYear: 1987,
      startMonth: 10,
      endYear: null,
      endMonth: null,
      description: 'Fed cuts rates aggressively after Black Monday crash, creating implicit floor for markets',
      counterfactualDescription: 'What if no Fed put? Markets correct more sharply but bubbles less likely to reach 2008 scale',
      transmissions: [
        { target: 'federal_reserve', field: 'crisis_response_aggressiveness', effect: 'Set to 0.8', detail: 'Aggressive rate cuts in crises' },
        { target: 'stock_market', field: 'investor_risk_tolerance', effect: 'Multiply × 1.2', detail: 'Moral hazard - investors take more risk' },
        { target: 'firm', field: 'leverage_tolerance', effect: 'Multiply × 1.15', detail: 'Firms lever up knowing Fed backstop' }
      ]
    },
    {
      id: 'sl_crisis_1989',
      name: 'S&L Crisis',
      category: 'CrisisResponse',
      startYear: 1989,
      startMonth: 1,
      endYear: 1991,
      endMonth: 12,
      description: 'Savings & Loan deregulation leads to speculation and ~1,000 bank failures',
      counterfactualDescription: 'What if S&Ls stayed regulated? Less real estate speculation, different regional development',
      transmissions: [
        { target: 'commercial_bank (small)', field: 'bad_debt', effect: 'Multiply × 5.0', detail: '~1000 banks fail' },
        { target: 'housing_market', field: 'price_index', effect: 'Multiply × 0.85', detail: 'Regional housing downturn' },
        { target: 'government', field: 'spending', effect: 'Add $130B', detail: 'RTC resolution costs' }
      ]
    },
    {
      id: 'nafta_1994',
      name: 'NAFTA Implementation',
      category: 'TradePolicy',
      startYear: 1994,
      startMonth: 1,
      endYear: null,
      endMonth: null,
      description: 'North American Free Trade Agreement increases trade openness and manufacturing competition',
      counterfactualDescription: 'No NAFTA — less outsourcing but higher consumer prices, stronger manufacturing employment',
      transmissions: [
        { target: 'foreign_sector', field: 'trade_openness', effect: 'Multiply × 1.3', detail: 'Increased trade flows' },
        { target: 'firm (manufacturing)', field: 'labor_demand', effect: 'Multiply × 0.95', detail: 'Gradual manufacturing job loss' },
        { target: 'firm (manufacturing)', field: 'input_costs', effect: 'Multiply × 0.90', detail: 'Cheaper imported inputs' }
      ]
    },
    {
      id: 'glass_steagall_repeal_1999',
      name: 'Glass-Steagall Repeal',
      category: 'FinancialRegulation',
      startYear: 1999,
      startMonth: 11,
      endYear: null,
      endMonth: null,
      description: 'Gramm-Leach-Bliley Act allows banks to engage in securities trading and underwriting',
      counterfactualDescription: 'Banks stay separated — 2008 crisis smaller or prevented? Less TBTF concentration',
      transmissions: [
        { target: 'commercial_bank', field: 'allowed_activities', effect: 'Enable securities trading', detail: 'Banks can now trade securities at scale' },
        { target: 'commercial_bank', field: 'max_leverage_ratio', effect: 'Multiply × 1.5', detail: 'Can take on more risk' },
        { target: 'commercial_bank', field: 'mbs_creation_rate', effect: 'Multiply × 3.0', detail: 'Massive securitization increase' }
      ]
    },
    {
      id: 'china_wto_2001',
      name: 'China WTO Entry (China Shock)',
      category: 'TradePolicy',
      startYear: 2001,
      startMonth: 12,
      endYear: null,
      endMonth: null,
      description: 'China joins WTO, leading to 2-2.4M US manufacturing job losses 1999-2011',
      counterfactualDescription: 'No China shock — manufacturing employment stays higher, stronger middle class, but higher consumer prices',
      transmissions: [
        { target: 'foreign_sector', field: 'imports', effect: 'Multiply × 2.5', detail: 'Imports from China surge over 10 years' },
        { target: 'firm (manufacturing)', field: 'competitive_pressure', effect: 'Multiply × 2.0', detail: 'Intense import competition' },
        { target: 'firm (manufacturing)', field: 'n_employees', effect: 'Shift distribution', detail: 'Manufacturing employment declines ~30% over 10 years' },
        { target: 'household', field: 'purchasing_power', effect: 'Multiply × 1.05', detail: 'Cheaper goods offset some wage loss' }
      ]
    },
    {
      id: 'bush_tax_cuts_2001_2003',
      name: 'Bush Tax Cuts',
      category: 'TaxPolicy',
      startYear: 2001,
      startMonth: 6,
      endYear: null,
      endMonth: null,
      description: 'Economic Growth and Tax Relief Reconciliation Act and Jobs and Growth Tax Relief Act',
      counterfactualDescription: 'Clinton-era rates continue — higher revenue, potentially less debt, slower inequality growth',
      transmissions: [
        { target: 'government', field: 'income_tax_brackets', effect: 'Set top rate 39.6% → 35%', detail: 'Income tax reduction' },
        { target: 'government', field: 'capital_gains_rate', effect: 'Set 20% → 15%', detail: 'Capital gains tax cut (2003)' },
        { target: 'government', field: 'dividend_tax_rate', effect: 'Set ordinary income → 15%', detail: 'Dividend tax cut (2003)' },
        { target: 'stock_market', field: 'dividend_attractiveness', effect: 'Multiply × 1.3', detail: 'Lower dividend tax makes stocks more attractive' }
      ]
    },
    {
      id: 'sec_leverage_2004',
      name: 'SEC Leverage Rule Change',
      category: 'FinancialRegulation',
      startYear: 2004,
      startMonth: 4,
      endYear: null,
      endMonth: null,
      description: 'SEC allows investment banks to exceed 12:1 leverage ratio, reaching 30:1+',
      counterfactualDescription: 'Investment banks stay at 12:1 leverage — 2008 crisis far less severe',
      transmissions: [
        { target: 'commercial_bank (large)', field: 'max_leverage_ratio', effect: 'Set to 30:1', detail: 'Massive leverage increase from ~12:1' },
        { target: 'commercial_bank (large)', field: 'mbs_holdings', effect: 'Multiply × 3.0', detail: 'Banks massively increase MBS positions' }
      ]
    },
    {
      id: 'housing_bubble_2003_2007',
      name: 'Housing Bubble Formation',
      category: 'HousingPolicy',
      startYear: 2003,
      startMonth: 1,
      endYear: 2007,
      endMonth: 6,
      description: 'Convergence of low rates, loose lending standards, and securitization creates housing bubble',
      counterfactualDescription: 'What if Fed raised rates sooner or lending standards stayed tight?',
      transmissions: [
        { target: 'commercial_bank', field: 'lending_standards', effect: 'Set to 0.2', detail: 'Extremely loose - NINJA loans, ~100% approval' },
        { target: 'household', field: 'home_purchase_probability', effect: 'Multiply × 2.0', detail: 'Speculative buying frenzy' },
        { target: 'housing_market', field: 'speculation_share', effect: 'Set to 0.25', detail: '25% of purchases speculative' },
        { target: 'landlord', field: 'entry_rate', effect: 'Multiply × 3.0', detail: 'Small landlords buy investment properties with easy mortgages' }
      ]
    },
    {
      id: 'financial_crisis_2008',
      name: 'Financial Crisis & Response',
      category: 'CrisisResponse',
      startYear: 2008,
      startMonth: 9,
      endYear: 2010,
      endMonth: 6,
      description: 'Housing bubble bursts triggering financial crisis; TARP, QE, and stimulus response',
      counterfactualDescription: 'What if Obama bailed out homeowners instead of banks? Or no intervention at all?',
      transmissions: [
        { target: 'commercial_bank', field: 'bad_debt', effect: 'Multiply × 20.0', detail: 'MBS losses cascade through system' },
        { target: 'federal_reserve', field: 'qe_purchases_monthly', effect: 'Set to $85B', detail: 'Quantitative easing begins' },
        { target: 'government', field: 'stimulus_spending', effect: 'Add $787B', detail: 'ARRA stimulus package' },
        { target: 'government', field: 'bank_bailout', effect: 'Add $700B', detail: 'TARP bank bailout' },
        { target: 'housing_market', field: 'foreclosure_rate', effect: 'Multiply × 10.0', detail: 'Foreclosure crisis' },
        { target: 'landlord (institutional)', field: 'acquisition_enabled', effect: 'Enable behavior', detail: 'Institutional buyers enter SFR market' }
      ]
    },
    {
      id: 'zirp_era_2009',
      name: 'Zero Interest Rate Policy',
      category: 'MonetaryPolicy',
      startYear: 2009,
      startMonth: 1,
      endYear: 2015,
      endMonth: 12,
      description: 'Federal funds rate held near zero for 7 years, forcing investors into risk assets',
      counterfactualDescription: 'What if Fed raised rates sooner (2011-2012)? Less asset price inflation',
      transmissions: [
        { target: 'federal_reserve', field: 'federal_funds_rate', effect: 'Set to 0.0025', detail: 'Near zero rates' },
        { target: 'stock_market', field: 'investor_risk_tolerance', effect: 'Multiply × 1.5', detail: 'TINA - "there is no alternative"' },
        { target: 'retirement_fund', field: 'equity_allocation', effect: 'Multiply × 1.1', detail: 'Pension funds forced into stocks' },
        { target: 'household', field: 'savings_interest_rate', effect: 'Set to 0.001', detail: 'Savers get nothing' }
      ]
    },
    {
      id: 'gig_economy_2010',
      name: 'Gig Economy Platform Birth',
      category: 'TechShock',
      startYear: 2010,
      startMonth: 1,
      endYear: 2020,
      endMonth: 12,
      description: 'Uber, Lyft, DoorDash, TaskRabbit create new employment category',
      counterfactualDescription: 'What if platform gig economy never developed? Different labor market dynamics',
      transmissions: [
        { target: 'gig_economy', field: 'platform_availability', effect: 'Ramp 0.05→1.0', detail: 'Platform availability grows over decade' },
        { target: 'individual (unemployed)', field: 'gig_entry_option', effect: 'Enable behavior', detail: 'Rapid entry to gig work becomes available' }
      ]
    },
    {
      id: 'institutional_sfr_2012',
      name: 'Institutional Single-Family Rental Wave',
      category: 'HousingPolicy',
      startYear: 2012,
      startMonth: 1,
      endYear: 2015,
      endMonth: 12,
      description: 'Blackstone and others buy 100,000s of foreclosed homes, converting owner-occupied to rental',
      counterfactualDescription: 'What if institutional buyers were blocked? Higher homeownership rate maintained',
      transmissions: [
        { target: 'landlord (REIT)', field: 'acquisition_rate', effect: 'Multiply × 10.0', detail: 'Massive institutional entry' },
        { target: 'housing_market', field: 'homeownership_rate', effect: 'Add -0.02', detail: '2% decline as homes convert to rentals' },
        { target: 'housing_market', field: 'rental_supply', effect: 'Multiply × 1.05', detail: 'More rental stock but institutional pricing power' }
      ]
    },
    {
      id: 'tcja_2017',
      name: 'Tax Cuts and Jobs Act',
      category: 'TaxPolicy',
      startYear: 2018,
      startMonth: 1,
      endYear: null,
      endMonth: null,
      description: 'Corporate tax rate cut from 35% to 21%, triggering record stock buybacks',
      counterfactualDescription: 'What if corporate rate stayed at 35%? $1T+ less in buybacks, different inequality trajectory',
      transmissions: [
        { target: 'government', field: 'corporate_tax_rate', effect: 'Set 35% → 21%', detail: 'Major corporate tax cut' },
        { target: 'firm', field: 'after_tax_profit', effect: 'Multiply × 1.22', detail: '~22% more after-tax profit' },
        { target: 'firm', field: 'buyback_propensity', effect: 'Multiply × 1.3', detail: 'Tax windfall flows to buybacks' },
        { target: 'government', field: 'revenue', effect: 'Multiply × 0.85', detail: 'Revenue loss' }
      ]
    },
    {
      id: 'covid_2020',
      name: 'COVID-19 Pandemic & Response',
      category: 'CrisisResponse',
      startYear: 2020,
      startMonth: 3,
      endYear: 2021,
      endMonth: 12,
      description: 'Pandemic shutdown with massive fiscal and monetary response: $5T stimulus, eviction moratoriums',
      counterfactualDescription: 'What if UBI instead of PPP? What if no lockdowns? Different distributional effects',
      transmissions: [
        { target: 'firm (services, hospitality)', field: 'revenue', effect: 'Multiply × 0.3', detail: '70% revenue loss for affected sectors' },
        { target: 'government', field: 'transfer_spending', effect: 'Add $5T', detail: 'Massive stimulus: checks, PPP, enhanced UI' },
        { target: 'federal_reserve', field: 'qe_purchases_monthly', effect: 'Set to $120B', detail: 'QE infinity' },
        { target: 'housing_market', field: 'eviction_moratorium', effect: 'Enable 18 months', detail: 'No evictions for 18 months' },
        { target: 'individual', field: 'remote_work_enabled', effect: 'Set to 0.35', detail: '~35% of workers go remote' }
      ]
    },
    {
      id: 'rate_hikes_2022',
      name: 'Aggressive Rate Hike Cycle',
      category: 'MonetaryPolicy',
      startYear: 2022,
      startMonth: 3,
      endYear: 2023,
      endMonth: 7,
      description: 'Fed raises rates from 0% to 5.5% to combat inflation, causing housing market freeze',
      counterfactualDescription: 'What if Fed moved slower or not at all? Different inflation/employment tradeoffs',
      transmissions: [
        { target: 'federal_reserve', field: 'federal_funds_rate', effect: 'Ramp 0.0025→0.055', detail: 'Aggressive tightening cycle' },
        { target: 'housing_market', field: 'mortgage_rate', effect: 'Set 3% → 7.5%', detail: 'Mortgage rates follow fed funds' },
        { target: 'housing_market', field: 'transaction_volume', effect: 'Multiply × 0.5', detail: 'Market freezes - lock-in effect' },
        { target: 'commercial_bank (regional)', field: 'bond_portfolio_losses', effect: 'Add unrealized losses', detail: 'SVB-style losses on long bonds' }
      ]
    },
    {
      id: 'ai_deployment_2024',
      name: 'AI Mass Deployment',
      category: 'TechShock',
      startYear: 2024,
      startMonth: 1,
      endYear: null,
      endMonth: null,
      description: 'Large language models and AI systems begin mass deployment across knowledge work',
      counterfactualDescription: 'What if AI development slowed or was regulated? Different displacement timeline',
      transmissions: [
        { target: 'firm', field: 'ai_adoption_rate', effect: 'Varies by scenario', detail: 'Key scenario parameter' },
        { target: 'individual', field: 'ai_displacement_probability', effect: 'Varies by occupation', detail: 'Knowledge work most exposed first' },
        { target: 'firm', field: 'productivity_multiplier', effect: 'AI productivity gains', detail: 'Output per worker increases dramatically' }
      ]
    }
  ];
}

function getStructuralTrends() {
  return [
    {
      id: 'buyback_rise',
      name: 'Corporate Stock Buybacks Rise',
      parameter: 'firm.buyback_propensity',
      keyframes: [
        { year: 1986, value: 0.05 },
        { year: 1995, value: 0.15 },
        { year: 2005, value: 0.40 },
        { year: 2015, value: 0.50 },
        { year: 2024, value: 0.60 }
      ],
      counterfactualDescription: 'What if buybacks stayed illegal after SEC Rule 10b-18? Profits flow to wages/investment instead of shareholders'
    },
    {
      id: 'union_decline',
      name: 'Private Union Membership Decline',
      parameter: 'firm.union_density',
      keyframes: [
        { year: 1986, value: 0.15 },
        { year: 1995, value: 0.11 },
        { year: 2005, value: 0.08 },
        { year: 2015, value: 0.07 },
        { year: 2024, value: 0.06 }
      ],
      counterfactualDescription: 'What if unions hadn\'t declined? Higher wages, more DB pensions, harder layoffs'
    },
    {
      id: 'db_to_dc_shift',
      name: 'Defined Benefit to 401(k) Shift',
      parameter: 'retirement.private_db_rate',
      keyframes: [
        { year: 1986, value: 0.38 },
        { year: 1995, value: 0.25 },
        { year: 2005, value: 0.15 },
        { year: 2015, value: 0.10 },
        { year: 2024, value: 0.09 }
      ],
      counterfactualDescription: 'What if DB pensions survived? Less individual market risk, different crash dynamics'
    },
    {
      id: 'passive_investing_rise',
      name: 'Passive Index Fund Growth',
      parameter: 'stock_market.passive_share',
      keyframes: [
        { year: 1986, value: 0.01 },
        { year: 1995, value: 0.05 },
        { year: 2005, value: 0.15 },
        { year: 2015, value: 0.35 },
        { year: 2024, value: 0.50 }
      ],
      counterfactualDescription: 'What if all investing stayed active? More price discovery, less bubble amplification'
    },
    {
      id: 'gig_platform_rise',
      name: 'Gig Economy Platform Availability',
      parameter: 'gig_economy.platform_availability',
      keyframes: [
        { year: 1986, value: 0.05 },
        { year: 2010, value: 0.05 },
        { year: 2015, value: 0.30 },
        { year: 2020, value: 0.80 },
        { year: 2024, value: 1.0 }
      ],
      counterfactualDescription: 'What if gig platforms never developed? Different labor market shock absorption'
    },
    {
      id: 'healthcare_cost_rise',
      name: 'Healthcare Cost Share of Income',
      parameter: 'household.healthcare_share',
      keyframes: [
        { year: 1986, value: 0.10 },
        { year: 1995, value: 0.12 },
        { year: 2005, value: 0.15 },
        { year: 2015, value: 0.17 },
        { year: 2024, value: 0.18 }
      ],
      counterfactualDescription: 'What if healthcare costs stayed at 10% of GDP? More disposable income, different consumption patterns'
    },
    {
      id: 'market_concentration',
      name: 'Market Concentration Index',
      parameter: 'sector.concentration_index',
      keyframes: [
        { year: 1986, value: 0.25 },
        { year: 1995, value: 0.28 },
        { year: 2005, value: 0.32 },
        { year: 2015, value: 0.36 },
        { year: 2024, value: 0.40 }
      ],
      counterfactualDescription: 'What if antitrust was enforced? Lower markups, more competition, different profit distribution'
    },
    {
      id: 'tuition_inflation',
      name: 'College Tuition Real Growth Rate',
      parameter: 'university.real_tuition_growth',
      keyframes: [
        { year: 1986, value: 0.03 },
        { year: 1995, value: 0.04 },
        { year: 2005, value: 0.05 },
        { year: 2015, value: 0.03 },
        { year: 2024, value: 0.02 }
      ],
      counterfactualDescription: 'What if tuition only tracked inflation? Less student debt, different education access patterns'
    },
    {
      id: 'securitization_rate',
      name: 'Mortgage Securitization Rate',
      parameter: 'mbs_pool.agency_share',
      keyframes: [
        { year: 1986, value: 0.46 },
        { year: 1995, value: 0.50 },
        { year: 2005, value: 0.55 },
        { year: 2015, value: 0.65 },
        { year: 2024, value: 0.68 }
      ],
      counterfactualDescription: 'What if mortgages stayed on bank books? Different risk distribution, possibly smaller housing bubbles'
    },
    {
      id: 'housing_supply_constraint',
      name: 'Housing Construction Elasticity Decline',
      parameter: 'housing_market.construction_elasticity',
      keyframes: [
        { year: 1986, value: 0.8 },
        { year: 1995, value: 0.7 },
        { year: 2005, value: 0.6 },
        { year: 2015, value: 0.4 },
        { year: 2024, value: 0.35 }
      ],
      counterfactualDescription: 'What if NIMBY zoning was overridden? More housing supply, lower price volatility'
    },
    {
      id: 'immigration_rate',
      name: 'Annual Immigration Level',
      parameter: 'demographics.annual_immigration',
      keyframes: [
        { year: 1986, value: 800000 },
        { year: 1995, value: 900000 },
        { year: 2005, value: 1100000 },
        { year: 2015, value: 1000000 },
        { year: 2024, value: 1200000 }
      ],
      counterfactualDescription: 'What if immigration was halved or doubled? Different labor supply, demographic, and demand dynamics'
    },
    {
      id: 'financialization',
      name: 'Financial Sector Income Share',
      parameter: 'firm.financial_income_share',
      keyframes: [
        { year: 1986, value: 0.10 },
        { year: 1995, value: 0.15 },
        { year: 2005, value: 0.25 },
        { year: 2015, value: 0.20 },
        { year: 2024, value: 0.22 }
      ],
      counterfactualDescription: 'What if finance stayed a smaller sector? Less rent-seeking, more productive investment'
    }
  ];
}

function getCounterfactualScenarios() {
  return [
    {
      id: 'obama_homeowner_bailout',
      title: 'What if Obama bailed out homeowners?',
      description: 'Branch from 2008 crisis response: redirect TARP funds to mortgage principal reduction instead of bank bailouts',
      branchYear: 2008,
      branchMonth: 9,
      modifiedEvents: ['financial_crisis_2008'],
      expectedImpact: 'Fewer foreclosures, maintained consumption, housing wealth preserved, but some banks might fail'
    },
    {
      id: 'no_greenspan_put',
      title: 'What if no Greenspan put?',
      description: 'Disable Fed crisis intervention doctrine - no aggressive rate cuts after crashes',
      branchYear: 1987,
      branchMonth: 10,
      modifiedEvents: ['greenspan_put_1987'],
      expectedImpact: 'Markets correct more sharply but bubbles less likely to reach dangerous scale'
    },
    {
      id: 'buybacks_stayed_illegal',
      title: 'What if buybacks stayed illegal?',
      description: 'Disable stock buyback rise trend - corporate profits flow to wages/investment instead',
      branchYear: 1982,
      branchMonth: 1,
      modifiedEvents: ['buyback_rise'],
      expectedImpact: 'Lower inequality, more business investment, different stock market dynamics'
    },
    {
      id: 'glass_steagall_survived',
      title: 'What if Glass-Steagall survived?',
      description: 'Disable Glass-Steagall repeal - banks stay separated from investment banking',
      branchYear: 1999,
      branchMonth: 11,
      modifiedEvents: ['glass_steagall_repeal_1999'],
      expectedImpact: '2008 crisis smaller or prevented, less TBTF concentration, different financial structure'
    },
    {
      id: 'no_china_shock',
      title: 'What if no China shock?',
      description: 'Disable China WTO entry - no massive import competition in manufacturing',
      branchYear: 2001,
      branchMonth: 12,
      modifiedEvents: ['china_wto_2001'],
      expectedImpact: 'Manufacturing employment stays higher, stronger middle class, but higher consumer prices'
    },
    {
      id: 'unions_didnt_decline',
      title: 'What if unions hadn\'t declined?',
      description: 'Disable union decline trend - private union density stays at 1980s levels',
      branchYear: 1986,
      branchMonth: 1,
      modifiedEvents: ['union_decline'],
      expectedImpact: 'Higher wages, more DB pensions, harder layoffs, different inequality trajectory'
    },
    {
      id: 'db_pensions_survived',
      title: 'What if DB pensions survived?',
      description: 'Disable DB to DC shift - defined benefit pensions remain dominant',
      branchYear: 1986,
      branchMonth: 1,
      modifiedEvents: ['db_to_dc_shift'],
      expectedImpact: 'Less individual market risk, different crash dynamics, stable retirement security'
    },
    {
      id: 'no_tcja_2017',
      title: 'What if no TCJA 2017?',
      description: 'Disable Tax Cuts and Jobs Act - corporate rate stays at 35%',
      branchYear: 2017,
      branchMonth: 12,
      modifiedEvents: ['tcja_2017'],
      expectedImpact: '$1T+ less in buybacks, lower inequality growth, higher government revenue'
    },
    {
      id: 'ubi_instead_of_ppp',
      title: 'What if UBI instead of PPP?',
      description: 'Modify COVID response to provide Universal Basic Income instead of PPP loans',
      branchYear: 2020,
      branchMonth: 3,
      modifiedEvents: ['covid_2020'],
      expectedImpact: 'Money flows to households instead of business owners, different distributional effects'
    }
  ];
}

function getExpansionEntities(): EntityDefinition[] {
  return [
    {
      name: 'MBSPool',
      priority: 'P1',
      agentCount: 1,
      properties: [
        { field: 'total_outstanding', type: 'f64', stateConfig: 'state', default: '$12T', notes: 'Total MBS outstanding (agency + private)', isNew: true },
        { field: 'agency_share', type: 'f32', stateConfig: 'state', default: '0.46', notes: 'Fraction that is agency MBS (rises to ~68% by 2023)', isNew: true },
        { field: 'monthly_principal_payments', type: 'f64', stateConfig: 'state', default: '0', notes: 'Cash flow from mortgage payments', isNew: true },
        { field: 'monthly_defaults', type: 'f64', stateConfig: 'state', default: '0', notes: 'Mortgage defaults absorbed', isNew: true },
        { field: 'fed_holdings', type: 'f64', stateConfig: 'state', default: '0', notes: 'MBS held by Federal Reserve (QE)', isNew: true },
        { field: 'pension_fund_holdings', type: 'f64', stateConfig: 'state', default: '0', notes: 'Held by retirement funds', isNew: true }
      ]
    },
    {
      name: 'GigEconomy',
      priority: 'P2',
      agentCount: 1,
      properties: [
        { field: 'platform_availability', type: 'f32', stateConfig: 'state', default: 'varies', notes: '0.0 (pre-2010) → 1.0 (post-2020)', isNew: true },
        { field: 'avg_hourly_rate', type: 'f64', stateConfig: 'state', default: '0', notes: 'Average gig wage', isNew: true },
        { field: 'n_active_gig_workers', type: 'u32', stateConfig: 'state', default: '0', notes: 'Currently working gig', isNew: true },
        { field: 'saturation_factor', type: 'f32', stateConfig: 'state', default: '1.0', notes: 'When too many workers → lower earnings', isNew: true }
      ]
    }
  ];
}

function getExpansionFlows(): FlowDefinition[] {
  return [
    { name: 'Rent Payment', source: 'Household', destination: 'Landlord', trigger: 'Monthly', amount: '~30% of income', frequency: 'Monthly', category: 'Landlord/MBS', isNew: true },
    { name: 'Landlord Mortgage Payment', source: 'Landlord', destination: 'MBS Pool/Bank', trigger: 'Monthly', amount: 'P&I on rental properties', frequency: 'Monthly', category: 'Landlord/MBS', isNew: true },
    { name: 'MBS Cash Flow Distribution', source: 'MBS Pool', destination: 'Pension funds/investors', trigger: 'Monthly', amount: 'Principal & interest flow-through', frequency: 'Monthly', category: 'Landlord/MBS', isNew: true },
    { name: '401(k) Contribution', source: 'Individual', destination: 'RetirementFund', trigger: 'Monthly (employed only)', amount: '6-15% of wage', frequency: 'Monthly', category: 'Retirement', isNew: true },
    { name: '401(k) Withdrawal', source: 'RetirementFund', destination: 'Individual', trigger: 'Retirement/hardship', amount: 'Varies', frequency: 'As needed', category: 'Retirement', isNew: true },
    { name: 'DB Pension Benefit', source: 'RetirementFund', destination: 'Individual', trigger: 'Monthly (retirees)', amount: '% of final salary × years', frequency: 'Monthly', category: 'Retirement', isNew: true },
    { name: 'Retirement Fund Equity Purchases', source: 'RetirementFund', destination: 'StockMarket', trigger: 'Monthly', amount: 'Contributions × equity allocation', frequency: 'Monthly', category: 'Retirement', isNew: true },
    { name: 'Tuition Payment', source: 'Individual', destination: 'University (Firm)', trigger: 'Monthly (enrolled)', amount: '$500-$11K annual', frequency: 'Semester', category: 'Education', isNew: true },
    { name: 'Student Loan Origination', source: 'Bank/Government', destination: 'Individual', trigger: 'Enrollment', amount: 'Tuition - aid - family contrib', frequency: 'Semester', category: 'Education', isNew: true },
    { name: 'Student Loan Repayment', source: 'Individual', destination: 'Bank/Government', trigger: 'Monthly (post-graduation)', amount: '10-year standard payment', frequency: 'Monthly', category: 'Education', isNew: true },
    { name: 'Gig Platform Revenue', source: 'Household (consumer)', destination: 'Individual (gig worker)', trigger: 'Monthly', amount: '50-70% of prior W2 wage', frequency: 'Monthly', category: 'Gig Economy', isNew: true },
    { name: 'Self-Employment Tax', source: 'Individual (gig)', destination: 'Government', trigger: 'Monthly', amount: '15.3% (full FICA)', frequency: 'Quarterly', category: 'Gig Economy', isNew: true },
    { name: 'Property Foreclosure → Institutional Purchase', source: 'Bank', destination: 'Landlord (REIT)', trigger: 'Crisis event', amount: 'Bulk purchase discounts', frequency: 'Crisis periods', category: 'Landlord/MBS', isNew: true }
  ];
}

function updateEntityPriorities(entities: EntityDefinition[]): EntityDefinition[] {
  const priorityUpdates: Record<string, string> = {
    'Landlord': 'P1',  // P2 → P1
    'PensionFund': 'P1', // Already P1 but expanding to RetirementFund
    'University': 'P1'   // P3 → P1
  };

  return entities.map(entity => ({
    ...entity,
    priority: priorityUpdates[entity.name] || entity.priority
  }));
}

function build() {
  console.log('Building datamodel.json...');

  const entitySpecContent = fs.readFileSync(ENTITY_SPEC_PATH, 'utf-8');
  const { principles, designQuestions, priorities, entities, flowsData } = parseEntitySpec(entitySpecContent);

  const occupationRows = parseCSVWithComments(OCCUPATIONS_PATH);
  const occupations = parseOccupations(occupationRows);

  const industryRows = parseCSVWithComments(INDUSTRIES_PATH);
  const industries = parseIndustries(industryRows);

  const mixRows = parseCSVWithComments(INDUSTRY_OCCUPATION_MIX_PATH);
  const industryOccupationMix = parseIndustryOccupationMix(mixRows);

  const paramsContent = fs.readFileSync(PARAMS_PATH, 'utf-8');
  const parsedParams: unknown = JSON.parse(paramsContent);
  const paramsSummary = parseParamsSummary(isRecord(parsedParams) ? parsedParams : {});

  // Add new data from expansion specs
  const regimeEvents = getRegimeEvents();
  const structuralTrends = getStructuralTrends();
  const counterfactualScenarios = getCounterfactualScenarios();
  const expansionEntities = getExpansionEntities();
  const expansionFlows = getExpansionFlows();

  // Update entity priorities per expansion v2
  const updatedEntities = updateEntityPriorities(entities);
  const allEntities = [...updatedEntities, ...expansionEntities];
  const allFlows = [...flowsData, ...expansionFlows];

  const output = {
    generatedAt: new Date().toISOString(),
    version: '2.0',
    principles,
    designQuestions,
    priorities,
    entities: allEntities.map((e) => ({
      name: e.name,
      priority: e.priority,
      agentCount: e.agentCount,
      propertyCount: e.properties.length,
      memoryEstimateMB: estimateMemory(e),
      properties: e.properties,
    })),
    flows: allFlows,
    regimeEvents,
    structuralTrends,
    counterfactualScenarios,
    expansionEntities: expansionEntities.map((e) => ({
      name: e.name,
      priority: e.priority,
      agentCount: e.agentCount,
      propertyCount: e.properties.length,
      memoryEstimateMB: estimateMemory(e),
      properties: e.properties,
    })),
    expansionFlows,
    occupations,
    industries,
    industryOccupationMix,
    parameters: paramsSummary,
  };

  const outputDir = path.dirname(OUTPUT_PATH);
  if (!fs.existsSync(outputDir)) fs.mkdirSync(outputDir, { recursive: true });
  fs.writeFileSync(OUTPUT_PATH, JSON.stringify(output, null, 2));

  console.log(`✓ Wrote ${OUTPUT_PATH}`);
  console.log(`  - Entities: ${allEntities.length}`);
  console.log(`  - Flows: ${allFlows.length}`);
  console.log(`  - Regime Events: ${regimeEvents.length}`);
  console.log(`  - Structural Trends: ${structuralTrends.length}`);
  console.log(`  - Counterfactual Scenarios: ${counterfactualScenarios.length}`);
  console.log(`  - Occupations: ${occupations.length}`);
  console.log(`  - Industries: ${industries.length}`);
  console.log(`  - Parameters: ${paramsSummary.totalParams}`);
}


build();
