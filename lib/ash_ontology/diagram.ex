# SPDX-FileCopyrightText: 2026 Luke Galea
#
# SPDX-License-Identifier: MIT

defmodule AshOntology.Diagram do
  @moduledoc """
  The model map's live diagram (`AshA2ui.Diagram.Source`): one hop chain per
  type whose rows come from somewhere else — a façade walking down through its
  row source to the table it reads, a strangled view walking down to its legacy
  relation.

  `owned` types draw nothing: their rows come from their own table, which the
  type row itself names. The graph is derived from the generated overlay, so it
  is drawn once per build and carries no marker: nothing here moves.
  """

  @behaviour AshA2ui.Diagram.Source

  alias AshOntology.Overlay

  @empty "flowchart LR\n  empty([\"No type here reads through a hop chain\"])"

  @impl true
  def diagram(_context) do
    {nodes, edges} =
      Overlay.resources()
      |> Enum.filter(&(&1.hops != []))
      |> Enum.map(&chain/1)
      |> Enum.reduce({[], []}, fn {nodes, edges}, {all_nodes, all_edges} ->
        {all_nodes ++ nodes, all_edges ++ edges}
      end)

    nodes = nodes |> Enum.uniq_by(&elem(&1, 0)) |> Enum.sort()
    edges = Enum.uniq(edges)

    if nodes == [] do
      {:ok, %{source: @empty, markers: []}}
    else
      {:ok, %{source: render(nodes, edges), markers: []}}
    end
  end

  # One chain: its type's node first, then each hop's target node and the edge
  # to it, `{nodes, edges}`.
  defp chain(entry) do
    {pieces, _last} =
      Enum.map_reduce(entry.hops, {id(entry.module), label(entry.module, entry.kind)}, fn
        hop, {from_id, from_label} ->
          target = hop["source"] || relation_label(hop["relation"])
          target_id = id(target)
          hop_kind = hop["kind"] || "hop"

          node = if from_id == target_id, do: nil, else: {target_id, target}
          edge = %{from: from_id, to: target_id, label: hop_kind}
          {[{from_id, from_label}, node, edge], {target_id, target}}
      end)

    pieces = pieces |> List.flatten() |> Enum.reject(&is_nil/1)

    {Enum.filter(pieces, &is_tuple/1), Enum.filter(pieces, &is_map/1)}
  end

  defp render(nodes, edges) do
    node_lines = Enum.map(nodes, fn {id, label} -> ~s(  #{id}["#{escape(label)}"]) end)

    edge_lines =
      Enum.map(edges, fn edge -> ~s(  #{edge.from} -->|"#{edge.label}"| #{edge.to}) end)

    "flowchart LR\n" <> Enum.join(node_lines ++ edge_lines, "\n")
  end

  defp label(module, kind), do: "#{module} (#{kind})"

  defp relation_label(nil), do: "no relation"

  defp relation_label(relation) do
    schema = Map.get(relation, "schema")
    table = Map.get(relation, "table")
    "#{schema}.#{table}"
  end

  # Mermaid node ids: letters, digits and underscores, never starting with a
  # digit (`AshStrangler.Lineage.sanitize/1` is the package's own rule).
  defp id(name) do
    sanitized =
      name
      |> to_string()
      |> String.replace(~r/[^A-Za-z0-9_]/, "_")

    if Regex.match?(~r/^[A-Za-z_]/, sanitized), do: sanitized, else: "n_#{sanitized}"
  end

  # Mermaid reads a `"` inside a label as the end of the label; a `#` starts a
  # style directive. Drop both rather than guess what the renderer would make of
  # them.
  defp escape(label), do: String.replace(label, ~r/["#]/, "'")
end
