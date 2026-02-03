# Expression Parser and Evaluator for Declarative Rules
# Part of Phase 2.5: Enables expressions like "mpc * income + 0.02 * wealth"

module Expressions

export parse_expression, evaluate_expression, ExpressionContext
export Expr, NumberLiteral, FieldRef, BinaryOp, UnaryOp, FunctionCall

#==============================================================================#
# AST Node Types
#==============================================================================#

"""
Abstract base type for expression AST nodes.
"""
abstract type Expr end

"""
    NumberLiteral

A numeric constant.
"""
struct NumberLiteral <: Expr
    value::Float64
end

"""
    FieldRef

A reference to an entity field.
"""
struct FieldRef <: Expr
    name::String
end

"""
    BinaryOp

A binary operation (e.g., a + b, a * b).
"""
struct BinaryOp <: Expr
    op::Symbol      # :add, :sub, :mul, :div
    left::Expr
    right::Expr
end

"""
    UnaryOp

A unary operation (e.g., -x).
"""
struct UnaryOp <: Expr
    op::Symbol      # :neg
    operand::Expr
end

"""
    FunctionCall

A function call (e.g., min(a, b)).
"""
struct FunctionCall <: Expr
    name::String
    args::Vector{Expr}
end

#==============================================================================#
# Tokenizer
#==============================================================================#

"""
Token types for the expression parser.
"""
@enum TokenType begin
    TOK_NUMBER
    TOK_IDENT
    TOK_PLUS
    TOK_MINUS
    TOK_STAR
    TOK_SLASH
    TOK_LPAREN
    TOK_RPAREN
    TOK_COMMA
    TOK_EOF
end

"""
    Token

A token from the expression lexer.
"""
struct Token
    type::TokenType
    value::String
    pos::Int
end

"""
    tokenize(input::String) -> Vector{Token}

Convert an expression string to a list of tokens.
"""
function tokenize(input::String)::Vector{Token}
    tokens = Token[]
    i = 1
    n = length(input)
    
    while i <= n
        c = input[i]
        
        # Skip whitespace
        if isspace(c)
            i += 1
            continue
        end
        
        # Number (integer or float)
        if isdigit(c) || (c == '.' && i < n && isdigit(input[i+1]))
            start = i
            while i <= n && (isdigit(input[i]) || input[i] == '.')
                i += 1
            end
            push!(tokens, Token(TOK_NUMBER, input[start:i-1], start))
            continue
        end
        
        # Identifier (field name or function name)
        if isletter(c) || c == '_'
            start = i
            while i <= n && (isletter(input[i]) || isdigit(input[i]) || input[i] == '_')
                i += 1
            end
            push!(tokens, Token(TOK_IDENT, input[start:i-1], start))
            continue
        end
        
        # Operators and punctuation
        if c == '+'
            push!(tokens, Token(TOK_PLUS, "+", i))
            i += 1
        elseif c == '-'
            push!(tokens, Token(TOK_MINUS, "-", i))
            i += 1
        elseif c == '*'
            push!(tokens, Token(TOK_STAR, "*", i))
            i += 1
        elseif c == '/'
            push!(tokens, Token(TOK_SLASH, "/", i))
            i += 1
        elseif c == '('
            push!(tokens, Token(TOK_LPAREN, "(", i))
            i += 1
        elseif c == ')'
            push!(tokens, Token(TOK_RPAREN, ")", i))
            i += 1
        elseif c == ','
            push!(tokens, Token(TOK_COMMA, ",", i))
            i += 1
        else
            error("Unexpected character '$c' at position $i")
        end
    end
    
    push!(tokens, Token(TOK_EOF, "", n + 1))
    return tokens
end

#==============================================================================#
# Parser
#==============================================================================#

"""
    Parser

Recursive descent parser for expressions.
"""
mutable struct Parser
    tokens::Vector{Token}
    pos::Int
end

Parser(tokens::Vector{Token}) = Parser(tokens, 1)

"""
Current token.
"""
function current(p::Parser)::Token
    p.tokens[min(p.pos, length(p.tokens))]
end

"""
Advance to next token.
"""
function advance!(p::Parser)::Token
    tok = current(p)
    p.pos += 1
    return tok
end

"""
Check if current token matches type.
"""
function check(p::Parser, type::TokenType)::Bool
    current(p).type == type
end

"""
Advance if current token matches, error otherwise.
"""
function expect!(p::Parser, type::TokenType)::Token
    if !check(p, type)
        tok = current(p)
        error("Expected $(type), got $(tok.type) '$(tok.value)' at position $(tok.pos)")
    end
    return advance!(p)
end

"""
    parse_expression(input::String) -> Expr

Parse an expression string into an AST.

# Examples
```julia
expr = parse_expression("mpc * income + 0.02 * wealth")
expr = parse_expression("min(a, b)")
expr = parse_expression("-x + 5")
```
"""
function parse_expression(input::String)::Expr
    # Handle empty or whitespace-only input
    stripped = strip(input)
    if isempty(stripped)
        return NumberLiteral(0.0)
    end
    
    # Try to parse as a simple number first (fast path)
    try
        val = parse(Float64, stripped)
        return NumberLiteral(val)
    catch
        # Not a simple number, continue with full parse
    end
    
    tokens = tokenize(input)
    parser = Parser(tokens)
    expr = parse_expr(parser)
    
    # Ensure we consumed all tokens
    if !check(parser, TOK_EOF)
        tok = current(parser)
        error("Unexpected token '$(tok.value)' at position $(tok.pos)")
    end
    
    return expr
end

"""
Parse addition/subtraction level.
expr := term (('+' | '-') term)*
"""
function parse_expr(p::Parser)::Expr
    left = parse_term(p)
    
    while check(p, TOK_PLUS) || check(p, TOK_MINUS)
        op_tok = advance!(p)
        right = parse_term(p)
        op = op_tok.type == TOK_PLUS ? :add : :sub
        left = BinaryOp(op, left, right)
    end
    
    return left
end

"""
Parse multiplication/division level.
term := factor (('*' | '/') factor)*
"""
function parse_term(p::Parser)::Expr
    left = parse_factor(p)
    
    while check(p, TOK_STAR) || check(p, TOK_SLASH)
        op_tok = advance!(p)
        right = parse_factor(p)
        op = op_tok.type == TOK_STAR ? :mul : :div
        left = BinaryOp(op, left, right)
    end
    
    return left
end

"""
Parse unary operators and atoms.
factor := '-' factor | atom
"""
function parse_factor(p::Parser)::Expr
    if check(p, TOK_MINUS)
        advance!(p)
        operand = parse_factor(p)
        return UnaryOp(:neg, operand)
    end
    
    return parse_atom(p)
end

"""
Parse atoms: numbers, field refs, function calls, parenthesized expressions.
atom := NUMBER | IDENT | IDENT '(' args ')' | '(' expr ')'
"""
function parse_atom(p::Parser)::Expr
    # Number
    if check(p, TOK_NUMBER)
        tok = advance!(p)
        return NumberLiteral(parse(Float64, tok.value))
    end
    
    # Identifier (field ref or function call)
    if check(p, TOK_IDENT)
        tok = advance!(p)
        name = tok.value
        
        # Check for function call
        if check(p, TOK_LPAREN)
            advance!(p)  # consume '('
            args = parse_args(p)
            expect!(p, TOK_RPAREN)
            return FunctionCall(name, args)
        end
        
        # Plain field reference
        return FieldRef(name)
    end
    
    # Parenthesized expression
    if check(p, TOK_LPAREN)
        advance!(p)  # consume '('
        expr = parse_expr(p)
        expect!(p, TOK_RPAREN)
        return expr
    end
    
    tok = current(p)
    error("Unexpected token '$(tok.value)' at position $(tok.pos)")
end

"""
Parse function arguments.
args := expr (',' expr)*
"""
function parse_args(p::Parser)::Vector{Expr}
    args = Expr[]
    
    # Empty args
    if check(p, TOK_RPAREN)
        return args
    end
    
    # First argument
    push!(args, parse_expr(p))
    
    # Rest of arguments
    while check(p, TOK_COMMA)
        advance!(p)  # consume ','
        push!(args, parse_expr(p))
    end
    
    return args
end

#==============================================================================#
# Evaluator
#==============================================================================#

"""
    ExpressionContext

Context for evaluating expressions. Provides field values.
"""
struct ExpressionContext
    fields::Dict{String, Float64}
end

ExpressionContext() = ExpressionContext(Dict{String, Float64}())

"""
Create context from any object with named fields.
"""
function ExpressionContext(entity, computed_fields::Dict{String, Float64} = Dict{String, Float64}())
    fields = Dict{String, Float64}()
    
    # Copy computed fields first (can be overridden by entity fields)
    merge!(fields, computed_fields)
    
    # Extract numeric fields from entity
    for fname in fieldnames(typeof(entity))
        val = getfield(entity, fname)
        if val isa Number
            fields[string(fname)] = Float64(val)
        elseif val isa Bool
            fields[string(fname)] = val ? 1.0 : 0.0
        end
    end
    
    return ExpressionContext(fields)
end

"""
    evaluate_expression(expr::Expr, ctx::ExpressionContext) -> Float64

Evaluate an expression AST with the given context.
"""
function evaluate_expression(expr::Expr, ctx::ExpressionContext)::Float64
    if expr isa NumberLiteral
        return expr.value
    end
    
    if expr isa FieldRef
        val = get(ctx.fields, expr.name, nothing)
        if val === nothing
            @warn "Unknown field '$(expr.name)', using 0.0"
            return 0.0
        end
        return val
    end
    
    if expr isa BinaryOp
        left = evaluate_expression(expr.left, ctx)
        right = evaluate_expression(expr.right, ctx)
        
        if expr.op == :add
            return left + right
        elseif expr.op == :sub
            return left - right
        elseif expr.op == :mul
            return left * right
        elseif expr.op == :div
            if right == 0.0
                @warn "Division by zero, returning 0.0"
                return 0.0
            end
            return left / right
        end
    end
    
    if expr isa UnaryOp
        operand = evaluate_expression(expr.operand, ctx)
        if expr.op == :neg
            return -operand
        end
    end
    
    if expr isa FunctionCall
        args = [evaluate_expression(arg, ctx) for arg in expr.args]
        return evaluate_builtin(expr.name, args)
    end
    
    error("Unknown expression type: $(typeof(expr))")
end

"""
    evaluate_builtin(name::String, args::Vector{Float64}) -> Float64

Evaluate a built-in function.
"""
function evaluate_builtin(name::String, args::Vector{Float64})::Float64
    if name == "min"
        return minimum(args)
    elseif name == "max"
        return maximum(args)
    elseif name == "abs"
        length(args) == 1 || error("abs() takes 1 argument")
        return abs(args[1])
    elseif name == "sqrt"
        length(args) == 1 || error("sqrt() takes 1 argument")
        return sqrt(max(0.0, args[1]))  # Clamp to avoid domain error
    elseif name == "clamp"
        length(args) == 3 || error("clamp() takes 3 arguments (value, min, max)")
        return clamp(args[1], args[2], args[3])
    elseif name == "floor"
        length(args) == 1 || error("floor() takes 1 argument")
        return floor(args[1])
    elseif name == "ceil"
        length(args) == 1 || error("ceil() takes 1 argument")
        return ceil(args[1])
    elseif name == "round"
        length(args) == 1 || error("round() takes 1 argument")
        return round(args[1])
    else
        error("Unknown function: $name")
    end
end

#==============================================================================#
# Convenience Functions
#==============================================================================#

"""
    evaluate(input::String, ctx::ExpressionContext) -> Float64

Parse and evaluate an expression in one step.
"""
function evaluate(input::String, ctx::ExpressionContext)::Float64
    expr = parse_expression(input)
    return evaluate_expression(expr, ctx)
end

"""
    evaluate(input::String, fields::Dict{String, Float64}) -> Float64

Parse and evaluate with a simple field dictionary.
"""
function evaluate(input::String, fields::Dict{String, Float64})::Float64
    ctx = ExpressionContext(fields)
    return evaluate(input, ctx)
end

"""
    evaluate(input::String, entity) -> Float64

Parse and evaluate using an entity's fields.
"""
function evaluate(input::String, entity)::Float64
    ctx = ExpressionContext(entity)
    return evaluate(input, ctx)
end

export evaluate

end # module
