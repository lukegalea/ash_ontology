# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Overlay do
  @moduledoc """
  The generated ontology overlay (`docs/ontology.json`), read as the rows the
  model map shows.

  The file is the carrier: `mix ash_ontology.overlay` writes it from the
  compiled declarations and `--check` gates drift, so the page reads a file
  that CI has already agreed describes this build. The reader looks, in order,
  at the `:ash_ontology, :overlay_path` config entry when set, at the
  configured source app's `priv/ontology/ontology.json` (the copy a release
  carries), and at `docs/ontology.json` (dev and test).

  Nothing here reads a row of the application, asks for a tenant, or runs as
  an actor: the overlay describes the code and names no deployment. The one
  thing read beyond the file is the column lineage of a strangled resource,
  from `ash_strangler`'s declarations of that resource — the same public
  package that wrote the hop chain.

  The estate section (coverage, columns) resolves a strangled entry's resource
  module with `Module.safe_concat/1`: a name the compiled application does not
  hold raises, and no atom is ever made from file content.
  """

  @type entry :: %{
          required(:module) => String.t(),
          required(:domain) => String.t(),
          required(:kind) => String.t(),
          required(:phase) => String.t() | nil,
          required(:relation) => map() | nil,
          required(:hops) => [map()],
          required(:actions) => [map()],
          required(:relationships) => [map()]
        }

  # Sobelow reads `@sobelow_skip` out of the source AST; persisting it writes
  # the value into the beam's attribute chunk, which counts as a use.
  Module.register_attribute(__MODULE__, :sobelow_skip, persist: true)

  @doc """
  The whole overlay document, or the reason it could not be read. The error
  names the paths tried, so a missing regeneration says itself.
  """
  @spec read() :: {:ok, map()} | {:error, String.t()}
  def read do
    case Enum.find_value(paths(), &read_file/1) do
      {:ok, bytes} ->
        wrap(document(bytes))

      nil ->
        {:error,
         "the ontology overlay is missing (run #{AshOntology.Generator.task()}): " <>
           Enum.join(paths(), ", ")}
    end
  end

  @doc """
  The whole overlay document from `path`, or the reason it could not be read.

  Raises when the file's `format` is not what this package writes: a reader
  against a foreign format would misread every field, so the refusal names the
  command that regenerates the file.
  """
  @spec read(Path.t()) :: {:ok, map()} | {:error, String.t()}
  def read(path) do
    case read_file(path) do
      {:ok, bytes} ->
        wrap(document(bytes))

      nil ->
        {:error,
         "the ontology overlay is missing at #{path} (run #{AshOntology.Generator.task()})"}
    end
  end

  defp wrap(document) when is_map(document), do: {:ok, document}
  defp wrap(error), do: error

  defp document(bytes) do
    case Jason.decode(bytes) do
      {:ok, %{"format" => format} = decoded} when is_binary(format) ->
        if format == AshOntology.Document.format() do
          decoded
        else
          raise ArgumentError,
                "the overlay at hand is format #{inspect(format)}, but this package reads " <>
                  "#{inspect(AshOntology.Document.format())}; run #{AshOntology.Generator.task()}"
        end

      {:ok, _decoded} ->
        raise ArgumentError,
              "the overlay at hand carries no format tag; run #{AshOntology.Generator.task()}"

      {:error, error} ->
        {:error, "the overlay is not valid JSON: #{Exception.message(error)}"}
    end
  end

  @doc "One entry per resource, sorted by module."
  @spec resources() :: [entry()]
  def resources do
    case read() do
      {:ok, %{"resources" => entries}} when is_list(entries) ->
        entries
        |> Enum.map(&to_entry/1)
        |> Enum.sort_by(& &1.module)

      {:ok, _other} ->
        []

      {:error, reason} ->
        raise ArgumentError, reason
    end
  end

  @doc "The entry for `module`, or `nil`."
  @spec entry(String.t()) :: entry() | nil
  def entry(module), do: Enum.find(resources(), &(&1.module == module))

  @doc """
  The estate of every strangled entry: how much of the legacy relation the
  mapping covers, and each column's row.

  Coverage is the twin's own column set against the columns the mapping's
  sources name; both come from `ash_strangler` — the twin declares the legacy
  relation, and `AshStrangler.Lineage` builds the constructed column lineage
  the edge vocabulary (OpenLineage's) is read from.
  """
  @spec estates() :: [
          %{
            resource: String.t(),
            phase: String.t() | nil,
            coverage: String.t(),
            columns: [map()]
          }
        ]
  def estates do
    resources()
    |> Enum.filter(&(&1.kind == "strangled"))
    |> Enum.map(&estate/1)
  end

  defp estate(entry) do
    module = resource!(entry.module)
    {lineage_nodes, lineage_edges} = AshStrangler.Lineage.for_resource(module)
    twin = AshStrangler.Info.twin(module)

    twin_columns =
      twin
      |> Ash.Resource.Info.attributes()
      |> Map.new(fn attribute -> {to_string(attribute.name), attribute} end)

    legacy_nodes = Map.new(lineage_nodes, &{&1.id, &1})
    source_edges = Enum.filter(lineage_edges, &match?(%{side: :legacy}, legacy_nodes[&1.from]))
    by_source = Map.new(source_edges, &{legacy_nodes[&1.from].column, &1})

    covered = map_size(Map.take(twin_columns, Map.keys(by_source)))

    %{
      resource: entry.module,
      phase: phase(entry),
      coverage: "#{covered} of #{map_size(twin_columns)} legacy columns mapped",
      columns: columns(module, twin_columns, by_source)
    }
  end

  defp phase(entry), do: entry.phase && ":#{entry.phase}"

  defp columns(module, twin_columns, by_source) do
    declared_unmapped = declared_unmapped(module)

    twin_columns
    |> Enum.map(fn {column, attribute} ->
      case Map.get(by_source, column) do
        nil ->
          %{
            column: column,
            type: type_of(attribute),
            maps_to: unmapped_reason(column, declared_unmapped),
            classification: ""
          }

        edge ->
          %{
            column: column,
            type: type_of(attribute),
            maps_to: "#{edge.attribute} (#{edge.combinator})",
            classification: classification(edge)
          }
      end
    end)
    |> Enum.sort_by(& &1.column)
  end

  defp classification(edge) do
    [to_string(edge.subtype), "invertible: #{edge.invertible}"]
    |> Enum.reject(&is_nil/1)
    |> Enum.join(" · ")
  end

  defp declared_unmapped(module) do
    module
    |> AshStrangler.Info.unmapped()
    |> Enum.flat_map(fn unmapped -> Enum.map(List.wrap(unmapped.attributes), &to_string/1) end)
    |> MapSet.new()
  end

  defp unmapped_reason(column, declared_unmapped) do
    if MapSet.member?(declared_unmapped, column), do: "declared unmapped", else: "not mapped"
  end

  defp type_of(nil), do: ""
  defp type_of(attribute), do: inspect(attribute.type)

  # -- one entry -------------------------------------------------------------

  defp to_entry(e) when is_map(e) do
    %{
      module: e["module"],
      domain: e["domain"],
      kind: e["kind"],
      phase: e["phase"],
      relation: e["relation"],
      hops: e["hops"] || [],
      actions: e["actions"] || [],
      relationships: e["relationships"] || []
    }
  end

  @doc "The relation as one readable string: `MyApp.Repo · strangler.users`."
  @spec relation_string(map() | nil) :: String.t()
  def relation_string(nil), do: "no relation"

  def relation_string(relation) when is_map(relation) do
    relation_string(
      Map.get(relation, "repo"),
      Map.get(relation, "schema"),
      Map.get(relation, "table")
    )
  end

  def relation_string(nil, schema, table), do: "#{schema}.#{table}"

  def relation_string(repo, nil, table), do: "#{repo} · #{table}"
  def relation_string(repo, schema, table), do: "#{repo} · #{schema}.#{table}"

  @doc """
  The hop chain as one readable string: each hop's kind, its source resource and
  its declared relation, in the chain's order — a façade's chain walks down to
  what its source itself reads.
  """
  @spec hops_string([map()]) :: String.t()
  def hops_string([]), do: ""

  def hops_string(hops) do
    Enum.map_join(hops, " → ", fn hop ->
      [hop["kind"], hop["source"], relation_string(hop["relation"])]
      |> Enum.reject(&is_nil/1)
      |> Enum.join(" ")
    end)
  end

  @doc "The action's posture, effects and lineage edges, as readable cells."
  @spec action_string(map()) :: %{posture: String.t(), effects: String.t(), edges: String.t()}
  def action_string(action) do
    %{
      posture: posture(action),
      effects: effects(action),
      edges: edges(action)
    }
  end

  defp posture(%{"posture" => posture}) when is_map(posture) do
    approval = Map.get(posture, "approval") || "none"

    case Map.get(posture, "approver_role") do
      nil -> approval
      role -> "#{approval} (#{role})"
    end
  end

  defp posture(_action), do: ""

  defp effects(%{"effects" => effects}) when is_list(effects) do
    Enum.map_join(effects, "; ", fn
      %{"op" => op, "target" => target} -> "#{op} #{target}"
      %{"op" => op} -> op
      other -> inspect(other)
    end)
  end

  defp effects(_action), do: ""

  # The lineage edges: what runs the action (an Oban trigger or scheduler, a
  # process a pack starts, a recipe) and what it signals. Each field is omitted
  # when empty, so the cell reads empty rather than "none".
  defp edges(action) do
    [
      {"emits", &signal_name/1},
      {"listens", & &1},
      {"oban", &edge_name/1},
      {"bpmn", & &1},
      {"recipes", & &1}
    ]
    |> Enum.flat_map(fn {key, render} ->
      values = action[key] || []
      if values == [], do: [], else: ["#{key}: #{Enum.map_join(values, ", ", render)}"]
    end)
    |> Enum.join(", ")
  end

  # The overlay writes a signal as `Module.signal`; the map shows the signal.
  defp signal_name("Module." <> rest) do
    case String.split(rest, ".", parts: 2) do
      [_module, signal] -> signal
      _one_piece -> rest
    end
  end

  defp signal_name(other), do: other

  defp edge_name(%{"name" => name}), do: name
  defp edge_name(name) when is_binary(name), do: name
  defp edge_name(other), do: inspect(other)

  # -- paths and modules -----------------------------------------------------

  # The configured overlay path comes first (a host that keeps the file
  # somewhere else names it here); then priv in a release, then docs in dev
  # and test. Only one of the last two exists.
  @doc "The paths the reader tries, in order: the configured overlay path, then priv, then docs."
  @spec paths() :: [String.t()]
  def paths do
    [overlay_path()] ++
      priv_paths() ++
      [Path.join(File.cwd!(), "docs/ontology.json")]
  end

  defp overlay_path, do: Application.get_env(:ash_ontology, :overlay_path)

  defp priv_paths do
    case Application.get_env(:ash_ontology, :source) do
      nil ->
        []

      source ->
        try do
          [Path.join(:code.priv_dir(source.otp_app()), "ontology/ontology.json")]
        rescue
          _ -> []
        end
    end
  end

  # The paths are this module's own list (config, priv, docs) — a path the
  # build chose, never request input.
  @sobelow_skip ["Traversal.FileModule"]
  defp read_file(path) do
    case path && File.read(path) do
      {:ok, bytes} -> {:ok, bytes}
      _ -> nil
    end
  end

  @doc """
  The resource module an overlay entry names. `Module.safe_concat/1` refuses a
  piece that is not already an atom, so a file naming a module this build does
  not compile raises instead of minting one.
  """
  @spec resource!(String.t()) :: module()
  def resource!(name) do
    Module.safe_concat(String.split(name, "."))
  rescue
    ArgumentError ->
      reraise ArgumentError,
              "the overlay names #{name}, which this build does not compile",
              __STACKTRACE__
  end
end
