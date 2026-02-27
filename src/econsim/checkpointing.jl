# DEPRECATED: Warmup-era checkpointing infrastructure.
# As of 2026-02-27, the simulator starts directly from 1986 struct defaults
# (init_mode=:scratch). Checkpoint mode is retained for backward compatibility
# but is no longer the default or recommended path.
#
# The anchor target scoring system (AnchorTargetSpec, etc.) is also deprecated —
# parameter validation now lives in config/param_metadata/*.yaml per-parameter.

# Original header: Anchor checkpointing and anchor target contracts for warmup-free baseline runs.

using Dates
using Random
using Serialization
using YAML

const ANCHOR_TARGET_SCHEMA_VERSION = "anchor-target-v1"
const ANCHOR_CHECKPOINT_SCHEMA_VERSION = "anchor-checkpoint-v1"

const DEFAULT_ANCHOR_TARGET_PATH = joinpath(
    dirname(dirname(@__DIR__)),
    "config",
    ".archived/anchors-warmup-era",
    "anchor_1986.yaml",
)

const DEFAULT_ANCHOR_CHECKPOINT_PATH = joinpath(
    dirname(dirname(@__DIR__)),
    "data",
    ".archived/checkpoints-warmup-era",
    "anchor_1986_default.jls",
)

const REQUIRED_ANCHOR_METRICS = (
    "unemployment_rate",
    "inflation",
    "debt_to_gdp",
    "avg_wage",
    "avg_price",
    "active_firm_ratio",
    "home_price_to_income",
    "stock_pe_ratio",
)

const VALID_CHECKPOINT_SOURCE_MODES = (
    "warmup",
    "scratch",
    "adjusted",
    "legacy",
)

const _TARGET_ALLOWED_TOP_KEYS = Set([
    "schema_version",
    "anchor_id",
    "reference_date",
    "description",
    "metrics",
    "metadata",
])

const _TARGET_ALLOWED_METRIC_KEYS = Set([
    "target",
    "tolerance",
    "weight",
    "unit",
    "notes",
])

const _CHECKPOINT_TIMESTAMP_FORMAT = dateformat"yyyy-mm-ddTHH:MM:SS"

"""
    AnchorMetricTarget

Single metric target used by the 1986 anchor scoring system.
"""
@kwdef struct AnchorMetricTarget
    target::Float64
    tolerance::Float64
    weight::Float64 = 1.0
    unit::String = ""
    notes::String = ""
end

"""
    AnchorTargetSpec

Versioned contract for "1986 Month 1" anchor calibration targets.
"""
@kwdef struct AnchorTargetSpec
    schema_version::String = ANCHOR_TARGET_SCHEMA_VERSION
    anchor_id::String = "1986_month_1"
    reference_date::Date = Date(1986, 1, 1)
    description::String = ""
    metrics::Dict{String, AnchorMetricTarget} = Dict{String, AnchorMetricTarget}()
    metadata::Dict{String, Any} = Dict{String, Any}()
end

"""
    AnchorCheckpointV1

Versioned full-state checkpoint format for warmup-free simulation starts.
"""
@kwdef struct AnchorCheckpointV1
    schema_version::String = ANCHOR_CHECKPOINT_SCHEMA_VERSION
    anchor_id::String = "1986_month_1"
    created_at_utc::String = Dates.format(Dates.now(Dates.UTC), _CHECKPOINT_TIMESTAMP_FORMAT) * "Z"
    source_mode::String = "warmup"
    generator::String = "unknown"

    economy::Economy
    rng::Random.AbstractRNG
    params::EconomyParams
    last_metrics::StepMetrics

    summary::Dict{String, Any} = Dict{String, Any}()
    metadata::Dict{String, Any} = Dict{String, Any}()
end

default_anchor_target_path() = DEFAULT_ANCHOR_TARGET_PATH
default_anchor_checkpoint_path() = DEFAULT_ANCHOR_CHECKPOINT_PATH

required_anchor_metric_names() = collect(REQUIRED_ANCHOR_METRICS)

function _normalize_dict(value, context::String)::Dict{String, Any}
    if value isa NamedTuple
        return Dict{String, Any}(string(k) => v for (k, v) in pairs(value))
    elseif value isa AbstractDict
        return Dict{String, Any}(string(k) => v for (k, v) in pairs(value))
    else
        throw(ArgumentError("Expected dictionary at '$context', got $(typeof(value))."))
    end
end

function _normalize_optional_dict(value, context::String)::Dict{String, Any}
    isnothing(value) && return Dict{String, Any}()
    return _normalize_dict(value, context)
end

function _coerce_string(value, path::String; allow_empty::Bool = false)::String
    value isa AbstractString || throw(ArgumentError("Expected string at '$path', got $(typeof(value))."))
    text = strip(String(value))
    if !allow_empty && isempty(text)
        throw(ArgumentError("Expected non-empty string at '$path'."))
    end
    return text
end

function _coerce_float(value, path::String)::Float64
    value isa Real || throw(ArgumentError("Expected numeric value at '$path', got $(typeof(value))."))
    value_f = Float64(value)
    isfinite(value_f) || throw(ArgumentError("Expected finite numeric value at '$path', got $value_f."))
    return value_f
end

function _coerce_date(value, path::String)::Date
    if value isa Date
        return value
    end
    value isa AbstractString || throw(ArgumentError("Expected date string at '$path', got $(typeof(value))."))
    text = strip(String(value))
    try
        return Date(text)
    catch
        throw(ArgumentError("Invalid date at '$path': '$text' (expected YYYY-MM-DD)."))
    end
end

function _parse_metric_target(metric_name::String, raw_metric)::AnchorMetricTarget
    metric_dict = _normalize_dict(raw_metric, "metrics.$metric_name")

    for key in keys(metric_dict)
        if !(key in _TARGET_ALLOWED_METRIC_KEYS)
            valid = join(sort!(collect(_TARGET_ALLOWED_METRIC_KEYS)), ", ")
            throw(ArgumentError(
                "Unknown key '$key' at 'metrics.$metric_name'. Valid keys: $valid."
            ))
        end
    end

    haskey(metric_dict, "target") || throw(ArgumentError("Missing required key 'target' at 'metrics.$metric_name'."))
    haskey(metric_dict, "tolerance") || throw(ArgumentError("Missing required key 'tolerance' at 'metrics.$metric_name'."))

    target = _coerce_float(metric_dict["target"], "metrics.$metric_name.target")
    tolerance = _coerce_float(metric_dict["tolerance"], "metrics.$metric_name.tolerance")
    tolerance > 0 || throw(ArgumentError("Expected positive tolerance at 'metrics.$metric_name.tolerance', got $tolerance."))

    weight = haskey(metric_dict, "weight") ?
        _coerce_float(metric_dict["weight"], "metrics.$metric_name.weight") : 1.0
    weight >= 0 || throw(ArgumentError("Expected non-negative weight at 'metrics.$metric_name.weight', got $weight."))

    unit = haskey(metric_dict, "unit") ?
        _coerce_string(metric_dict["unit"], "metrics.$metric_name.unit"; allow_empty = true) : ""
    notes = haskey(metric_dict, "notes") ?
        _coerce_string(metric_dict["notes"], "metrics.$metric_name.notes"; allow_empty = true) : ""

    return AnchorMetricTarget(
        target = target,
        tolerance = tolerance,
        weight = weight,
        unit = unit,
        notes = notes,
    )
end

"""
    validate_anchor_target!(spec::AnchorTargetSpec) -> AnchorTargetSpec

Validate 1986 anchor target contract fields and required metric coverage.
"""
function validate_anchor_target!(spec::AnchorTargetSpec)::AnchorTargetSpec
    spec.schema_version == ANCHOR_TARGET_SCHEMA_VERSION || throw(ArgumentError(
        "Unsupported anchor target schema_version '$(spec.schema_version)'; expected '$ANCHOR_TARGET_SCHEMA_VERSION'."
    ))

    isempty(strip(spec.anchor_id)) && throw(ArgumentError("anchor_id cannot be empty."))
    isempty(spec.metrics) && throw(ArgumentError("Anchor target metrics cannot be empty."))

    missing_required = String[]
    for key in REQUIRED_ANCHOR_METRICS
        if !haskey(spec.metrics, key)
            push!(missing_required, key)
        end
    end
    if !isempty(missing_required)
        throw(ArgumentError(
            "Anchor target missing required metrics: $(join(sort!(missing_required), ", "))."
        ))
    end

    for (metric_name, metric) in spec.metrics
        isfinite(metric.target) || throw(ArgumentError("Metric '$metric_name' target must be finite."))
        isfinite(metric.tolerance) || throw(ArgumentError("Metric '$metric_name' tolerance must be finite."))
        metric.tolerance > 0 || throw(ArgumentError("Metric '$metric_name' tolerance must be > 0."))
        isfinite(metric.weight) || throw(ArgumentError("Metric '$metric_name' weight must be finite."))
        metric.weight >= 0 || throw(ArgumentError("Metric '$metric_name' weight must be >= 0."))
    end

    return spec
end

"""
    load_anchor_target(path::String = default_anchor_target_path()) -> AnchorTargetSpec

Load and validate a versioned anchor target YAML file.
"""
function load_anchor_target(path::String = DEFAULT_ANCHOR_TARGET_PATH)::AnchorTargetSpec
    normalized_path = abspath(path)
    isfile(normalized_path) || throw(ArgumentError("Anchor target file not found: $normalized_path"))

    raw = YAML.load_file(normalized_path)
    isnothing(raw) && throw(ArgumentError("Anchor target file is empty: $normalized_path"))

    root = _normalize_dict(raw, normalized_path)
    for key in keys(root)
        if !(key in _TARGET_ALLOWED_TOP_KEYS)
            valid = join(sort!(collect(_TARGET_ALLOWED_TOP_KEYS)), ", ")
            throw(ArgumentError("Unknown top-level key '$key' in $normalized_path. Valid keys: $valid."))
        end
    end

    haskey(root, "schema_version") || throw(ArgumentError("Missing required key 'schema_version' in $normalized_path."))
    haskey(root, "metrics") || throw(ArgumentError("Missing required key 'metrics' in $normalized_path."))

    schema_version = _coerce_string(root["schema_version"], "schema_version")
    anchor_id = haskey(root, "anchor_id") ?
        _coerce_string(root["anchor_id"], "anchor_id") : "1986_month_1"
    reference_date = haskey(root, "reference_date") ?
        _coerce_date(root["reference_date"], "reference_date") : Date(1986, 1, 1)
    description = haskey(root, "description") ?
        _coerce_string(root["description"], "description"; allow_empty = true) : ""

    metrics_raw = _normalize_dict(root["metrics"], "metrics")
    metrics = Dict{String, AnchorMetricTarget}()
    for (raw_metric_name, raw_metric) in metrics_raw
        metric_name = lowercase(strip(raw_metric_name))
        isempty(metric_name) && throw(ArgumentError("Metric names cannot be empty in $normalized_path."))
        if haskey(metrics, metric_name)
            throw(ArgumentError("Duplicate metric name '$metric_name' in $normalized_path."))
        end
        metrics[metric_name] = _parse_metric_target(metric_name, raw_metric)
    end

    metadata = haskey(root, "metadata") ?
        _normalize_dict(root["metadata"], "metadata") : Dict{String, Any}()

    spec = AnchorTargetSpec(
        schema_version = schema_version,
        anchor_id = anchor_id,
        reference_date = reference_date,
        description = description,
        metrics = metrics,
        metadata = metadata,
    )

    return validate_anchor_target!(spec)
end

function _validate_created_at_utc(value::String)
    endswith(value, "Z") || throw(ArgumentError(
        "created_at_utc must end with 'Z' (UTC suffix), got '$value'."
    ))
    stamp = value[1:end-1]
    try
        DateTime(stamp, _CHECKPOINT_TIMESTAMP_FORMAT)
    catch
        throw(ArgumentError(
            "Invalid created_at_utc '$value' (expected YYYY-MM-DDTHH:MM:SSZ)."
        ))
    end
end

"""
    validate_anchor_checkpoint!(checkpoint::AnchorCheckpointV1) -> AnchorCheckpointV1

Validate checkpoint schema and required state fields.
"""
function validate_anchor_checkpoint!(checkpoint::AnchorCheckpointV1)::AnchorCheckpointV1
    checkpoint.schema_version == ANCHOR_CHECKPOINT_SCHEMA_VERSION || throw(ArgumentError(
        "Unsupported checkpoint schema_version '$(checkpoint.schema_version)'; expected '$ANCHOR_CHECKPOINT_SCHEMA_VERSION'."
    ))

    isempty(strip(checkpoint.anchor_id)) && throw(ArgumentError("Checkpoint anchor_id cannot be empty."))
    _validate_created_at_utc(checkpoint.created_at_utc)

    mode = lowercase(strip(checkpoint.source_mode))
    if !(mode in VALID_CHECKPOINT_SOURCE_MODES)
        throw(ArgumentError(
            "Invalid checkpoint source_mode '$(checkpoint.source_mode)'. Valid values: $(join(VALID_CHECKPOINT_SOURCE_MODES, ", "))."
        ))
    end

    isempty(strip(checkpoint.generator)) && throw(ArgumentError("Checkpoint generator cannot be empty."))

    checkpoint.rng isa Random.AbstractRNG || throw(ArgumentError(
        "Checkpoint rng must be an AbstractRNG, got $(typeof(checkpoint.rng))."
    ))

    checkpoint.last_metrics.step >= 0 || throw(ArgumentError("Checkpoint last_metrics.step must be >= 0."))

    return checkpoint
end

"""
    create_anchor_checkpoint(; kwargs...) -> AnchorCheckpointV1

Create a validated `AnchorCheckpointV1` instance with normalized summary/metadata maps.
"""
function create_anchor_checkpoint(;
    economy::Economy,
    rng::Random.AbstractRNG,
    params::EconomyParams,
    last_metrics::StepMetrics,
    anchor_id::String = "1986_month_1",
    source_mode::String = "warmup",
    generator::String = "unknown",
    created_at_utc::Union{String, Nothing} = nothing,
    summary = nothing,
    metadata = nothing,
)::AnchorCheckpointV1
    checkpoint = AnchorCheckpointV1(
        schema_version = ANCHOR_CHECKPOINT_SCHEMA_VERSION,
        anchor_id = _coerce_string(anchor_id, "anchor_id"),
        created_at_utc = isnothing(created_at_utc) ?
            Dates.format(Dates.now(Dates.UTC), _CHECKPOINT_TIMESTAMP_FORMAT) * "Z" :
            _coerce_string(created_at_utc, "created_at_utc"),
        source_mode = lowercase(_coerce_string(source_mode, "source_mode")),
        generator = _coerce_string(generator, "generator"),
        economy = economy,
        rng = rng,
        params = params,
        last_metrics = last_metrics,
        summary = _normalize_optional_dict(summary, "summary"),
        metadata = _normalize_optional_dict(metadata, "metadata"),
    )
    return validate_anchor_checkpoint!(checkpoint)
end

function _get_field(data, key::Symbol)
    if hasproperty(data, key)
        return true, getproperty(data, key)
    elseif data isa AbstractDict
        if haskey(data, key)
            return true, data[key]
        elseif haskey(data, string(key))
            return true, data[string(key)]
        end
    end
    return false, nothing
end

function _legacy_checkpoint_to_v1(raw_data, path::String)::AnchorCheckpointV1
    required = (:economy, :rng, :params, :last_metrics)
    fields = Dict{Symbol, Any}()
    for key in required
        ok, value = _get_field(raw_data, key)
        ok || throw(ArgumentError(
            "Legacy checkpoint at '$path' is missing required field '$key'."
        ))
        fields[key] = value
    end

    ok_summary, summary_raw = _get_field(raw_data, :summary)
    summary = ok_summary ? _normalize_optional_dict(summary_raw, "summary") : Dict{String, Any}()

    metadata = Dict{String, Any}(
        "legacy_format" => true,
        "legacy_checkpoint_path" => path,
    )
    for key in (:seed, :n_households, :n_firms)
        ok, value = _get_field(raw_data, key)
        if ok
            metadata[string(key)] = value
        end
    end

    return create_anchor_checkpoint(
        economy = fields[:economy],
        rng = fields[:rng],
        params = fields[:params],
        last_metrics = fields[:last_metrics],
        source_mode = "legacy",
        generator = "legacy_phase1_checkpoint",
        summary = summary,
        metadata = metadata,
    )
end

"""
    save_anchor_checkpoint(path::String, checkpoint::AnchorCheckpointV1; validate::Bool = true) -> String

Serialize checkpoint to disk and return normalized output path.
"""
function save_anchor_checkpoint(
    path::String,
    checkpoint::AnchorCheckpointV1;
    validate::Bool = true,
)::String
    normalized_path = abspath(path)
    mkpath(dirname(normalized_path))

    validate && validate_anchor_checkpoint!(checkpoint)

    open(normalized_path, "w") do io
        serialize(io, checkpoint)
    end
    return normalized_path
end

"""
    load_anchor_checkpoint(path::String; allow_legacy::Bool = true, validate::Bool = true) -> AnchorCheckpointV1

Load checkpoint and optionally convert legacy Phase-1 checkpoint tuples to `AnchorCheckpointV1`.
"""
function load_anchor_checkpoint(
    path::String;
    allow_legacy::Bool = true,
    validate::Bool = true,
)::AnchorCheckpointV1
    normalized_path = abspath(path)
    isfile(normalized_path) || throw(ArgumentError("Checkpoint file not found: $normalized_path"))

    raw = try
        open(deserialize, normalized_path)
    catch err
        throw(ArgumentError(
            "Failed to deserialize checkpoint '$normalized_path'. " *
            "This can happen when checkpoints are produced by an incompatible Julia/serialization version. " *
            "Regenerate the checkpoint with the current toolchain. Root error: $(sprint(showerror, err))."
        ))
    end

    checkpoint = if raw isa AnchorCheckpointV1
        raw
    elseif allow_legacy
        _legacy_checkpoint_to_v1(raw, normalized_path)
    else
        throw(ArgumentError(
            "Checkpoint at '$normalized_path' is not an AnchorCheckpointV1 and allow_legacy=false."
        ))
    end

    validate && validate_anchor_checkpoint!(checkpoint)
    return checkpoint
end
