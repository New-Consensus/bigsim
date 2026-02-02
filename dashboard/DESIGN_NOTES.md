# CrashLab Design Notes

Quick reference for common pitfalls and patterns.

## Text Color Issues

### Headings in Dark Sections

**Problem:** Headings (h1-h6) have a global style `color: var(--color-ink)` which is dark. This overrides inherited `text-white` from parent containers.

**Symptoms:** White text shows up, but headings are invisible on dark backgrounds.

**Solutions:**
1. Add `text-white` directly to the heading element
2. Use the `.section-dark` class on the container
3. The CSS now has `.text-white h1, h2...` rules that fix this automatically

### Background Opacity with CSS Variables

**Problem:** Tailwind's `bg-opacity-*` utilities don't work with CSS variables like `bg-[var(--nc-violet)]`.

**Why:** `bg-opacity` modifies the alpha channel of Tailwind's built-in colors, not arbitrary CSS variables.

**Bad:**
```jsx
<div className="bg-[var(--nc-violet)] bg-opacity-15">
```

**Good:**
```jsx
<div style={{ backgroundColor: 'rgba(124, 58, 237, 0.15)' }}>
```

Or use the pre-defined color values:
- `--nc-violet: #7c3aed` → `rgba(124, 58, 237, 0.15)`
- `--nc-blue: #96a2ff` → `rgba(150, 162, 255, 0.15)`
- `--nc-green: #00b061` → `rgba(0, 176, 97, 0.15)`
- `--nc-red: #ee392e` → `rgba(238, 57, 46, 0.15)`
- `--nc-yellow: #e3ff04` → `rgba(227, 255, 4, 0.15)`

## Icons

### Lucide Icons in Mermaid Diagrams

We have `@iconify-json/lucide` installed. To use Lucide icons in Mermaid:

```tsx
// In MermaidDiagram component, register the icon pack:
mermaid.default.registerIconPacks([
  {
    name: 'lucide',
    loader: () => import('@iconify-json/lucide').then((m) => m.icons),
  },
]);

// In the chart definition:
const chart = `
flowchart LR
    A@{ icon: "lucide:scissors", label: "Job Cuts" }
    B@{ icon: "lucide:wallet", label: "Less Income" }
    A --> B
`;
```

## Color Palette

```css
--nc-dark: #191818      /* Near-black */
--nc-yellow: #e3ff04    /* Bright lime-yellow */
--nc-blue: #96a2ff      /* Soft periwinkle */
--nc-green: #00b061     /* Vibrant green */
--nc-red: #ee392e       /* Alert red */
--nc-violet: #7c3aed    /* Purple */
--nc-cream: #f8f6ef     /* Background cream */
```
