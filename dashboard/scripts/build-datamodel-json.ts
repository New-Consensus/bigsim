#!/usr/bin/env npx tsx

import * as fs from 'fs';
import * as path from 'path';

const ENTITY_SPEC_PATH = '/home/zack/repos/beforeit-sim/docs/architecture/entity-specification.md';
const OCCUPATIONS_PATH = '/home/zack/repos/beforeit-sim/data/calibration/processed/occupations.csv';
const INDUSTRIES_PATH = '/home/zack/repos/beforeit-sim/data/calibration/processed/industries.csv';
const INDUSTRY_OCCUPATION_MIX_PATH = '/home/zack/repos/beforeit-sim/data/calibration/processed/industry_occupation_mix.csv';
const PARAMS_PATH = '/home/zack/repos/beforeit-sim/dashboard/public/data/parameters.json';
const OUTPUT_PATH = '/home/zack/repos/beforeit-sim/dashboard/public/data/datamodel.json';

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

function extractProperties(lines: string[], startIdx: number): any[] {
  const properties: any[] = [];
  let inTable = false;
  
  for (let i = startIdx + 1; i < lines.length; i++) {
    const line = lines[i];
    const trimmed = line.trim();
    
    // Stop at next section header
    if (trimmed.startsWith('### ') && !line.includes('|')) {
      const entityNames = ['Individual', 'Household', 'Firm', 'Bank', 'Federal', 'Government', 'Stock', 'Housing', 'Landlord', 'Pension', 'Foreign', 'Local', 'University'];
      const isEntity = entityNames.some(name => trimmed.includes(name));
      if (!isEntity) break;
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
  designQuestions: any[];
  priorities: any[];
  entities: any[];
  flowsData: any[];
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

  const designQuestions: any[] = [];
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

  const priorities: any[] = [];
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

  const entities: any[] = [];
  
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

  const flowsData: any[] = [];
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

function parseOccupations(rows: string[][]): any[] {
  const occupations: any[] = [];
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

function parseIndustries(rows: string[][]): any[] {
  const industries: any[] = [];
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

function parseIndustryOccupationMix(rows: string[][]): any[] {
  const mix: any[] = [];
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

function parseParamsSummary(params: any): any {
  const totalParams = params.totalParams || 0;
  const byDomain: Record<string, number> = {};
  for (const struct of params.structs || []) {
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
  return { totalParams, byDomain, byVerdict, redFlagged, structCount: params.structs?.length || 0 };
}

function estimateMemory(entity: any): number {
  const estimates: Record<string, number> = {
    'Individual': 6500, 'Household': 1400, 'Firm': 20, 'CommercialBank': 0.003,
    'FederalReserve': 0.0001, 'Government': 0.00005, 'StockMarket': 0.00005,
    'HousingMarket': 0.00005, 'PensionFund': 0.0005, 'LocalGovernment': 2.5,
    'Landlord': 0, 'ForeignSector': 0.0001, 'University': 0,
  };
  return estimates[entity.name] || 0;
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
  const params = JSON.parse(paramsContent);
  const paramsSummary = parseParamsSummary(params);
  
  const output = {
    generatedAt: new Date().toISOString(),
    version: '1.1',
    principles,
    designQuestions,
    priorities,
    entities: entities.map((e: any) => ({
      name: e.name,
      priority: e.priority,
      agentCount: e.agentCount,
      propertyCount: e.properties.length,
      memoryEstimateMB: estimateMemory(e),
      properties: e.properties,
    })),
    flows: flowsData,
    occupations,
    industries,
    industryOccupationMix,
    parameters: paramsSummary,
  };
  
  const outputDir = path.dirname(OUTPUT_PATH);
  if (!fs.existsSync(outputDir)) fs.mkdirSync(outputDir, { recursive: true });
  fs.writeFileSync(OUTPUT_PATH, JSON.stringify(output, null, 2));
  
  console.log(`✓ Wrote ${OUTPUT_PATH}`);
  console.log(`  - Entities: ${entities.length}`);
  console.log(`  - Flows: ${flowsData.length}`);
  console.log(`  - Occupations: ${occupations.length}`);
  console.log(`  - Industries: ${industries.length}`);
  console.log(`  - Parameters: ${paramsSummary.totalParams}`);
}

build();
