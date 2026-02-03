# Phase 2.5: Expression Parser

*Adding expression evaluation to the declarative rule engine.*

## Goal

Enable rules to use expressions like:
```yaml
actions:
  - target: consumption
    operation: set
    value: "mpc * income + 0.02 * wealth"
```

Currently, `value` must be a literal number. After Phase 2.5, it can be a math expression referencing entity fields.

## Status

- [x] Design expression grammar
- [x] Implement tokenizer
- [x] Implement parser (AST)
- [x] Implement evaluator
- [x] Add built-in functions (min, max, clamp, abs, sqrt, floor, ceil, round)
- [x] Update rule_engine.jl to use expression evaluator
- [x] Tests (90 passing)
- [x] Update rules.yaml with expression examples (already had them!)

## Completed: 2026-02-02

## Expression Grammar

```
expr     := term (('+' | '-') term)*
term     := factor (('*' | '/') factor)*
factor   := '-' factor | atom
atom     := NUMBER | FIELD | '(' expr ')' | FUNCTION '(' args ')'
args     := expr (',' expr)*
FIELD    := [a-z_][a-z0-9_]*
NUMBER   := [0-9]+ ('.' [0-9]+)?
FUNCTION := 'min' | 'max' | 'clamp' | 'abs' | 'sqrt'
```

## Examples

```yaml
# Simple field reference
value: "wage"

# Arithmetic
value: "mpc * income + 0.02 * wealth"

# Functions
value: "min(labor_gap * 0.15, employee_count * 0.15)"

# Nested
value: "clamp(markup * 1.02, 0.05, 0.50)"
```

## Implementation

### Token Types
- NUMBER: 123, 0.5, 1.05
- IDENT: field names, function names
- OP: +, -, *, /
- LPAREN, RPAREN
- COMMA

### AST Nodes
- NumberLiteral(value::Float64)
- FieldRef(name::String)
- BinaryOp(op::Symbol, left::Expr, right::Expr)
- UnaryOp(op::Symbol, operand::Expr)
- FunctionCall(name::String, args::Vector{Expr})

### Files
- `src/econsim/config/expressions.jl` - tokenizer, parser, evaluator
- `test/test_expressions.jl` - expression tests

## Notes

- Keep it simple - no conditionals, no assignments
- Expressions are read-only (evaluate to a value)
- All arithmetic is Float64
- Unknown fields return 0.0 with warning (fail soft)
