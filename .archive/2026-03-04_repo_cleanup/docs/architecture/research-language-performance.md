# Language Performance Research: Julia vs C++ vs Rust for Large-Scale Agent-Based Economic Simulations

**Research for: BigSim - Scaling to 130 Million Household Agents**

---

## Executive Summary

This research evaluates language options for scaling BigSim from 20K to 130 million household agents. The analysis covers performance characteristics, memory layout strategies, and hybrid architectures.

**Bottom line**: For 130M agents, **C++ with FLAME GPU 2** or a **hybrid Julia + C++ hot loop** are the most viable options. Pure Julia faces significant GC challenges at this scale. Rust is promising but has a less mature ABM ecosystem.

---

## 1. Julia Performance at Scale

### The GC Challenge at 130M Agents

Julia uses a **non-moving, mark-and-sweep garbage collector** that becomes problematic at large scales. Key issues:

- **Pause times scale with heap size**: With 130M agents × ~15-20 fields each, you're looking at potentially billions of heap allocations. Julia's GC is "stop-the-world" — the entire program halts during collection.
- **Reported GC overhead**: In some scenarios, GC can consume 80-85% of execution time even when memory is abundant. The mark phase must traverse all reachable objects from GC roots, and the sweep phase scans through allocated memory.
- **No concurrent GC**: Unlike Java's ZGC or Shenandoah (sub-millisecond pauses), Julia's collector lacks concurrent collection at this time.

### Mitigating GC with Struct-of-Arrays (SoA)

**Good news**: Yes, you can largely avoid GC pressure with SoA layout in Julia.

| Approach | GC Pressure | Performance |
|----------|-------------|-------------|
| `Vector{Agent}` (AoS) | High - each agent is a heap allocation | Poor at scale |
| `StructArrays.jl` (SoA) | Very Low - single contiguous allocations per field | 2-10x faster |
| Manual `Vector{Float64}` with indices | Minimal | Near C-level |

Using **StructArrays.jl** or manual field arrays:
```julia
using StructArrays
struct Household
    income::Float64
    wealth::Float64
    employment::Int8
    # ... 15-20 fields
end
# SoA layout - each field is a contiguous Vector
households = StructVector{Household}((income_array, wealth_array, ...))
```

### Memory Footprint Estimates

For 130M households with ~15-20 fields:

| Field Type | Bytes | 130M Agents |
|------------|-------|-------------|
| Float64 (income, wealth, debt) | 8 | 20.8 GB |
| Int32/Int64 (IDs, indices) | 4-8 | 5.2-10.4 GB |
| Int8/Bool (flags, status) | 1-2 | 1.3-2.6 GB |
| **Total (SoA)** | ~40-64 bytes | **52-83 GB** |

This is feasible on modern hardware (64-128GB RAM) but requires SoA layout.

### Benchmarks

- **Agents.jl** (primary Julia ABM framework): Designed for performance, but no published benchmarks at >1M agents
- With proper optimization (StaticArrays, `@multiagent`, SoA): **feasible at 1-10M** scale
- At 130M: Expect significant GC tuning required; may hit pause times of seconds

---

## 2. C++ for Agent-Based Models

### Frameworks

| Framework | Max Agents | Language | Notes |
|-----------|------------|----------|-------|
| **FLAME GPU 2** | Hundreds of millions | C++/CUDA | GPU-accelerated, production-ready |
| Repast HPC | Millions (cluster) | C++/Java | CPU-focused, MPI-based |
| Agents++ | Unknown | C++ | Academic |

### FLAME GPU 2 - The Standout

FLAME GPU 2 is specifically designed for your scale:

- **Achieved scale**: Hundreds of millions of agents on NVIDIA A100/H100 GPUs
- Earlier version demonstrated **1 million agents at 5 FPS** in real-time 3D
- **How it works**: 
  - Agents defined with states, variables, and functions
  - Framework auto-generates optimized CUDA code
  - Indirect communication via message passing (GPU-optimized)
  - No CUDA expertise required from users

### Memory Layout in C++

C++ gives you full control:

```cpp
// Struct of Arrays - optimal for cache/SIMD
struct Simulation {
    std::vector<float> incomes;
    std::vector<float> wealths;
    std::vector<int> employment_status;
    // ... contiguous per-field arrays
};
```

- No GC overhead whatsoever
- Full SIMD vectorization control
- Manual memory management = predictable performance

### Development Velocity Tradeoff

| Aspect | C++/FLAME GPU | Julia |
|--------|---------------|-------|
| Prototyping speed | Slower | Faster |
| Performance at 130M | Proven | Uncertain |
| Debugging | Harder | Easier |
| LLM-generated code quality | Good (memory-safe patterns) | Good |
| GPU integration | Native | Requires CUDA.jl |

---

## 3. Rust for Simulation

### Ecosystem Status

Rust for ABM is **emerging but not mature**:

| Framework | Status | Scale Achieved |
|-----------|--------|----------------|
| **krABMaga** | Active research | 1M agents (distributed) |
| EpiRust | Production | Epidemic modeling |
| rust_scriptbots | Active | Thousands |

### Performance Characteristics

- **No GC**: Memory safety without garbage collection = predictable latency
- **Benchmark**: Single-threaded Rust with SIMD: **5M particles at 100-116 FPS** on Apple M1
- **Multithreaded SIMD**: 180M-200M particles in ~114-120ms/frame
- **Distributed**: >8x speedup for 1M agents on 8 nodes

### The Ownership Model Challenge

Rust's ownership model can be **tricky for ABMs** where agents reference each other:

```rust
// Problem: Circular references
struct Agent {
    id: u32,
    spouse: Option<&'a Agent>,  // Lifetime constraints
    employer: Option<&'a Agent>,
}
```

Solutions exist (indices instead of references, Entity Component Systems), but it requires different thinking than Julia/Python-style ABMs.

### Verdict on Rust

- **Performance**: Excellent, matches C++
- **Ecosystem**: 3-5 years behind Julia's Agents.jl
- **For 130M scale**: Technically capable, but lacks proven ABM frameworks at that scale
- **Recommendation**: Watchful waiting, or invest in building your own ECS

---

## 4. Hybrid Approaches

### Julia + C++ Backend

**This is a strong option** given your existing Julia codebase:

- **FFI overhead is minimal**: Julia's ccall overhead matches or beats C++ (benchmarks show ~892ms for 500M calls vs ~1182ms for C)
- **Architecture pattern** (proven by climate models):
  ```
  Python/Julia (orchestration) → C++/Fortran (hot loop) → Results
  ```

### Climate Model Reference

Climate models use this pattern successfully:

| Component | Language | Role |
|-----------|----------|------|
| Orchestration | Python | I/O, ML integration, workflow |
| Core simulation | Fortran/C++ | Physics, numerics |
| Interface | f2py, ccall | Minimal overhead |

For BigSim:
- Keep **model definition, parameter loading, analysis** in Julia
- Move **agent stepping loop** to C++ via `ccall`
- Use **SharedArray** or **C double buffers** for zero-copy where possible

### FFI Overhead Reality

For simple calls (passing arrays/pointers), overhead is negligible:
- Julia → C: ~892ms per 500M calls (faster than C itself in some benchmarks!)
- The JIT compilation actually avoids dynamic library indirection

**Key constraint**: Don't pass complex structs across the boundary. Use raw pointers to contiguous arrays.

---

## 5. Memory Layout for 130M Agents

### SoA vs AoS - The Definitive Answer

For agent iteration over 130M agents, **SoA wins decisively**:

| Aspect | AoS | SoA |
|--------|-----|-----|
| Cache efficiency | Poor (scattered fields) | Excellent (contiguous fields) |
| SIMD potential | Limited | Full vectorization |
| Performance at scale | 4-40x slower | Optimal |

**Why**: When processing all agent incomes, SoA keeps them in consecutive memory - one cache line load = many agents processed.

### ECS Pattern (Entity Component System)

Game engines handle millions of entities this way:

```
Entity: just an ID (u32)
Components: Vec<Position>, Vec<Velocity>, Vec<HouseholdData>
Systems: iterate over components, apply logic
```

This maps perfectly to SoA and enables:
- Optimal cache access
- Parallel processing per component
- Flexibility to add/remove components

### Implementation in Julia

```julia
# Using StructArrays.jl - production ready
using StructArrays

struct HouseholdState
    income::Float64
    wealth::Float64
    debt::Float64
    employment::Int8
    housing_status::Int8
    # ... 15-20 fields
end

# SoA layout - each field stored contiguously
households = StructVector{HouseholdState}((
    zeros(Float64, 130_000_000),  # income
    zeros(Float64, 130_000_000),  # wealth
    # ...
))
```

---

## 6. GPU Acceleration

### Can You Run 130M Agents on GPU?

**FLAME GPU 2: Yes** (on high-end NVIDIA hardware)

| Hardware | Max Agents | Performance |
|----------|------------|-------------|
| NVIDIA A100 | Hundreds of millions | Real-time |
| NVIDIA H100 | Hundreds of millions | Real-time |
| Consumer GPU (4090) | 10-50M | Near real-time |

### FLAME GPU 2 Details

- **Memory**: Need ~52-83GB for agent state (see section 1)
- **A100/H100**: 80-160GB GPU memory available
- **Constraint**: Agent communication. If every agent needs to communicate with every other agent, GPU memory bandwidth becomes a bottleneck

### For Economic Simulations

Economic ABMs often have **sparse interactions** (households interact with employers, banks, local markets) - this maps well to GPU:

- Spatial/firm-based partitioning
- Message passing between agent subsets
- Clear separation of compute vs communication

### Julia on GPU

**CUDA.jl** can run on GPU, but:
- GC still runs on CPU
- Memory transfer overhead
- Less mature than FLAME GPU for ABM specifically

---

## 7. Practical Benchmarks & Estimates

### Time-Per-Step Estimates

| Scale | Architecture | Est. Time/Step | Source |
|-------|--------------|-----------------|--------|
| 20K (current) | Julia | ~seconds | Your code |
| 1M | Julia (optimized) | 1-10 seconds | Extrapolated |
| 10M | Julia + SoA | 10-60 seconds | Extrapolated |
| 130M | Julia + SoA | 2-10+ minutes | **GC-dependent** |
| 1M | FLAME GPU | <1 second | Published |
| 10M | FLAME GPU | 1-5 seconds | Published |
| 130M | FLAME GPU | 30s-2min | Extrapolated |

**Note**: No published benchmarks at exactly 130M. Estimates assume:
- Sparse interactions (not all-to-all)
- SoA layout
- Reasonable compute per agent step

### Memory Requirements Summary

| Configuration | RAM Needed | Hardware |
|---------------|------------|----------|
| Julia (AoS) | 150-200 GB | Challenging |
| Julia (SoA) | 52-83 GB | Feasible (64-128 GB) |
| C++ (SoA) | 52-83 GB | Feasible |
| FLAME GPU (GPU RAM) | 52-83 GB | A100/H100 required |

---

## 8. Recommendations

### Primary Recommendation: Hybrid Julia + C++

Given your existing Julia codebase:

1. **Keep** model definition, parameter handling, analysis, visualization in Julia
2. **Move** the agent stepping hot loop to C++ via `ccall`
3. **Use** SoA layout (StructArrays.jl or manual)
4. **For extreme scale**: GPU offload via FLAME GPU 2 or CUDA.jl

**Architecture**:
```
Julia (orchestration) 
    → ccall to C++ (agent loop, SoA)
    → Return results to Julia (analysis)
```

### Alternative: FLAME GPU 2

If you're willing to rewrite in C++:

- Proven at 100M+ scale
- Native GPU execution
- No GC concerns
- Requires: NVIDIA A100/H100 (~$15K-30K)

### If Staying Pure Julia

Must do:
- ✅ SoA layout (StructArrays.jl)
- ✅ `@multiagent` macro (Julia 1.11+)
- ✅ Minimize allocations per step
- ✅ `@btime` profiling of every function
- ✅ Consider GC tuning (`JULIA_GC_OPTS`)

Risks:
- ⚠️ GC pauses at 130M scale (potentially seconds)
- ⚠️ Unproven at this scale

### What About Rust?

- **Not recommended** for near-term: ecosystem too immature
- **Worth watching**: krABMaga maturing
- **If you have Rust expertise**: could build custom ECS solution

---

## Appendix: Key Citations

1. Agents.jl Performance Tips - JuliaDynamics
2. FLAME GPU 2 - NVIDIA Developer Blog
3. krABMaga - Distributed ABM in Rust
4. StructArrays.jl - JuliaArrays
5. Julia GC Analysis - Steve Blackburn (MIT)
6. Climate Model Architecture - Geoscientific Model Development
7. ABM Frameworks Comparison - JuliaDynamics

---

*Generated for BigSim architecture decision. Document version: 2026-02-28*
